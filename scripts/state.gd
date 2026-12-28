extends RefCounted
## Rules: needs, time, rent, skills, bonds and saving. No scene code here.

signal notice(text: String)

const Business := preload("res://scripts/business.gd")
const Order := preload("res://scripts/order.gd")

static var save_path := "user://neon_lease.json"
const MORNING := 420.0 # 7:00
const LOFT := 25000 # what the loft costs
const RENT := 150
## The layout of the city, by the build that last moved the venues. A save with a lower number is told about it once.
const CITY := 16
const BGS := {
	"street": {"n": "Street kid", "d": "Charm 3, Body 2. Starts with 180 credits.", "s": {"tech": 1, "body": 2, "charm": 3}, "cr": 180},
	"corpo": {"n": "Corp dropout", "d": "Tech 2, Charm 2. Starts with 320 credits.", "s": {"tech": 2, "body": 1, "charm": 2}, "cr": 320},
	"tinker": {"n": "Hacker", "d": "Tech 4. Starts with 120 credits.", "s": {"tech": 4, "body": 1, "charm": 1}, "cr": 120},
}
const LOOKS := {"female": "Female", "male": "Male"}
const JACKETS := {"Magenta": "d9246f", "Cyan": "12968a", "Amber": "c07f12", "Violet": "5a3fd9", "Crimson": "a01c22", "Moss": "4c6a2c", "Bone": "c8c0b0", "Graphite": "34363e"}
## What the player can wear above and below the waist, with a line for the wardrobe. Any top goes with any bottom.
const TOPS := {
	"techwear": ["Techwear jacket", "Fitted, with a harness and gloves."], "street": ["Oversized tee", "Headphones included."],
	"racer": ["Racing jacket", "Open leather and goggles."], "suit": ["Suit jacket", "For places with carpets."],
	"coat": ["Long coat", "Keeps the acid off."], "summer": ["Resort shirt", "There is no resort."],
	"blouse": ["Silk blouse", "Synthetic silk. Real gold, allegedly."], "work": ["Work shirt", "Pockets that hold things."],
	"club": ["Club shirt", "Number 77. The club folded."], "shearling": ["Shearling jacket", "Warm collar, cold city."],
	"shoulder": ["Off-shoulder top", "For a night with a dance floor."], "lace": ["Lace top", "Lined, with a string of pearls."],
	"tank": ["Tank top", "Simple. Glows a little."],
}
## The third value is the colour each one has until another is chosen.
const LOWS := {
	"techwear": ["Techwear trousers", "Straps and combat boots.", "2c2a38"], "street": ["Baggy jeans", "Wide, with sneakers.", "47507c"],
	"slim": ["Slim trousers", "Tucked into boots.", "24232f"], "suit": ["Suit trousers", "Pressed. Polished shoes.", "1d1c28"],
	"coat": ["Cargo trousers", "Room for a small life.", "262833"], "summer": ["Shorts", "Optimistic.", "33323f"],
	"pencil": ["Pencil skirt", "Below the knee, with tights and loafers.", "262430"], "mini": ["Mini skirt", "With tights and tall boots.", "3a2f52"],
	"plaid": ["Plaid skirt", "With tights and combat boots.", "a83246"], "wrap": ["Wrap skirt", "With tights and sneakers.", "2f5a5c"],
	"tiered": ["Tiered skirt", "Three layers, all of them moving.", "5a3a6e"], "ruffle": ["Ruffled skirt", "Short, with tights and boots.", "1f1d28"],
}
## Whole outfits: name, line, top, bottom. The first is what older saves have on.
const FITS := {
	"techwear": ["Techwear", "Fitted jacket, harness, boots.", "techwear", "techwear"], "street": ["Street", "Oversized tee, wide jeans, headphones.", "street", "street"],
	"racer": ["Racer", "Leather jacket and goggles.", "racer", "slim"], "suit": ["Suit", "For places with carpets.", "suit", "suit"],
	"coat": ["Long coat", "Keeps the acid off.", "coat", "coat"], "summer": ["Resort", "Print shirt, shorts, shades. There is no resort.", "summer", "summer"],
	"plaid": ["Plaid", "Shearling jacket and a plaid skirt.", "shearling", "plaid"], "night": ["Night out", "Off-shoulder top and a tiered skirt.", "shoulder", "tiered"],
}
## Hairstyles, for everyone. The models are player/<look>_head_<name>.glb, made by assets/characters/source/hair.py.
const HAIRS := {
	"shaved": ["Shaved", "Nothing to hold on to."], "buzz": ["Buzz cut", "One setting. No regrets."], "rows": ["Cornrows", "Tight, and close to the head."],
	"mohawk": ["Spiked mohawk", "Mind the door frames."], "short": ["Short crop", "Combs itself."], "quiff": ["Quiff", "Up at the front."],
	"swept": ["Swept back", "Looks windy indoors."], "slick": ["Slicked down", "For meetings."], "curls": ["Short curls", "They do what they want."],
	"bob": ["Bob", "Covers one eye when it matters."], "slant": ["Slanted bob", "Long in front, short behind."], "fringe": ["Blunt fringe", "Cut with a ruler."],
	"lob": ["Long bob", "To the collar, turned in."], "box": ["Box braids", "Thirty thousand triangles of patience."], "long": ["Long and loose", "Past the shoulders."],
	"pony": ["Ponytail", "High, and out of the way."], "bun": ["Bun", "Holds a stylus."], "braid": ["Long braid", "Down the back."],
	"twin": ["Twin braids", "Two of them."], "crown": ["Braided bun", "Takes an hour. Took a second."],
}
## The hair somebody has until they choose another.
const OWN_HAIR := {"female": "bob", "male": "short"}
const DYES := {"Teal": "1d5c70", "Black": "17151b", "Brown": "4a2d1e", "Chestnut": "7a3b22", "Copper": "b4552a", "Blonde": "c9a066", "Silver": "b9bcc4",
	"Red": "b01a16", "Pink": "e0559a", "Violet": "6d3fc0", "Blue": "2c55c8", "Acid": "8fc92e"}
const JOBS := [{"n": "Data janitor", "pay": 120, "tech": 1, "shifts": 0}, {"n": "Junior analyst", "pay": 200, "tech": 4, "shifts": 3}, {"n": "Systems architect", "pay": 340, "tech": 7, "shifts": 8}]
## Titles in The Last Order, by how many followers it takes, and the thanks for one sermon before followers are counted.
const ORDER := [{"n": "Ladle Bearer", "flock": 0, "pay": 30}, {"n": "Voice of the Machine", "flock": 15, "pay": 60}, {"n": "Grand Oracle", "flock": 40, "pay": 100}]
const FLOCK_MAX := 80
const WARE := [{"id": "legs", "n": "Reflex legs", "d": "Move 35% faster.", "c": 450}, {"id": "gut", "n": "Synth stomach", "d": "Hunger drains 35% slower.", "c": 350},
	{"id": "heart", "n": "Aux heart", "d": "Energy drains 35% slower.", "c": 500}, {"id": "chip", "n": "Neural co-processor", "d": "+25% pay at Helix and on netruns.", "c": 700}]
const NEEDS := ["food", "energy", "clean", "fun", "social"]

var s := {}

## What a life has on: "top", "low", "jk" (colour of the top) "lc" (colour of the bottom, "" for its own),
## "hair" (style) or "hc" (colour of the hair).
## Saves from before hair could be chosen lack the last two. Saves from before tops and bottoms were separate only have "fit", and the oldest not even that.
static func worn(save_: Dictionary, part: String) -> String:
	match part:
		"jk":
			return save_.get("jk", "Magenta")
		"lc":
			return save_.get("lc", "")
		"hair":
			var style: String = save_.get("hair", "")
			return style if HAIRS.has(style) else OWN_HAIR[save_.get("look", "female")]
		"hc":
			var dye: String = save_.get("hc", "")
			return dye if DYES.has(dye) else "Teal"
	var all := TOPS if part == "top" else LOWS
	var fit: Array = FITS.get(save_.get("fit", "techwear"), FITS.techwear)
	var it: String = save_.get(part, "")
	return it if all.has(it) else fit[2 if part == "top" else 3]

## The same save with something else on: "top:lace", "low:mini", "fit:suit", "jk:Cyan", "lc:Moss", "hair:bun" or "hc:Copper".
static func dressed(save_: Dictionary, what: String) -> Dictionary:
	var next := save_.duplicate()
	var part := what.get_slice(":", 0)
	var it := what.get_slice(":", 1)
	if part == "fit":
		next.top = FITS[it][2]
		next.low = FITS[it][3]
		next.lc = ""
	elif part == "low":
		next.lc = ""
	next[part] = it
	return next

## The character model for what somebody looks like and wears.
static func model(save_: Dictionary) -> String:
	return _whole(save_, worn(save_, "top"), worn(save_, "low"))

## The same person in swimwear, for the shower.
static func bathing(save_: Dictionary) -> String:
	return _whole(save_, "swim", "swim")

static func _whole(save_: Dictionary, top: String, low: String) -> String:
	return "player/%s|%s|%s|%s|%s" % [save_.get("look", "female"), top, low, worn(save_, "hair"), DYES[worn(save_, "hc")]]

static func top_colour(save_: Dictionary) -> Color:
	return Color(JACKETS.get(worn(save_, "jk"), "d9246f"))

static func low_colour(save_: Dictionary) -> Color:
	return Color(JACKETS.get(worn(save_, "lc"), LOWS[worn(save_, "low")][2]))

func fresh(player_name: String, bg: String, jacket: String, look: String, fit := "techwear") -> void:
	var b: Dictionary = BGS[bg]
	rescued = false
	s = {"v": 1, "name": player_name, "look": look, "fit": fit, "jk": jacket, "day": 1, "min": 480.0, "cr": b.cr, "food": 75.0, "energy": 85.0, "clean": 80.0, "fun": 65.0, "social": 55.0,
		"sk": b.s.duplicate(), "rank": 0, "shifts": 0, "lastShift": 0, "debt": 0, "ware": {}, "rel": {}, "talked": {}, "loft": false,
		"x": 0.0, "z": 173.0, "city": CITY, "job": {}, "weather": true, "quality": 2}

static var rescued := false # the last load took the copy

static func load_save() -> Dictionary:
	# the copy from the save before is there in case the newest one is damaged
	for path in [save_path, save_path + ".bak"]:
		if FileAccess.file_exists(path):
			var d = JSON.parse_string(FileAccess.get_file_as_string(path))
			if d is Dictionary and int(d.get("v", 0)) == 1:
				rescued = path != save_path
				return d
	return {}

## False if it could not be written. What was saved before is still there then.
func save() -> bool:
	if s.is_empty():
		return false
	# write beside the save and swap it in, so a crash halfway never leaves a broken file
	var part := save_path + ".tmp"
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return false
	var whole := f.store_string(JSON.stringify(s))
	f.close()
	if not whole:
		return false
	if FileAccess.file_exists(save_path) and JSON.parse_string(FileAccess.get_file_as_string(save_path)) is Dictionary:
		DirAccess.copy_absolute(save_path, save_path + ".bak")
	return DirAccess.rename_absolute(part, save_path) == OK

func add_need(k: String, v: float) -> void:
	s[k] = clampf(s[k] + v, 0.0, 100.0)

func pass_time(mins: float, sleeping := false) -> void:
	var left := mins
	var news := []
	while left > 0.0:
		var step := minf(left, 30.0)
		var h := step / 60.0
		left -= step
		if not sleeping:
			add_need("energy", -h * 3.6 * (0.65 if s.ware.has("heart") else 1.0))
			add_need("fun", -h * 2.6)
			add_need("social", -h * (1.5 if partner() else 2.2))
		add_need("food", -h * (1.5 if sleeping else 3.8) * (0.65 if s.ware.has("gut") else 1.0))
		add_need("clean", -h * (0.8 if sleeping else 2.2))
		s.min += step
		if s.min >= 1440.0:
			s.min -= 1440.0
			s.day = int(s.day) + 1
			news = [_miss_sermon(), _pay_out()]
			s.weather = randf() < 0.65
			if (int(s.day) - 1) % 3 == 0 and not s.loft:
				s.debt = int(s.debt) + RENT
				news.append("Rent is due: %d credits. Pay at your Home Pod." % int(s.debt))
	news.append(Order.come_home(s))
	news = news.filter(func(t): return t != "")
	if news: # one message, or the last would push the others off the screen
		notice.emit(" ".join(news))

## Minutes until the next morning.
func till_morning() -> float:
	return fposmod(MORNING - s.min, 1440.0)

## Returns a sentence when the skill reaches a new level, otherwise "".
func train(k: String, amt: float) -> String:
	var before := int(floor(s.sk[k]))
	s.sk[k] = minf(10.0, s.sk[k] + amt)
	if int(floor(s.sk[k])) > before:
		return " %s is now %d." % [k.capitalize(), int(floor(s.sk[k]))]
	return ""

## Whether minigames are played. Lives from before the setting existed have them on.
func games_on() -> bool:
	return s.get("mini", true)

# ---------- The Last Order ----------
## Saves from before the job existed lack the key "cult": {on, flock, last (day of the last sermon)}, and what order.gd keeps in it.
func leads() -> bool:
	return s.get("cult", {}).get("on", false)

func flock() -> int:
	return int(s.get("cult", {}).get("flock", 0))

func order_rank() -> int:
	var rank := 0
	for i in ORDER.size():
		if flock() >= ORDER[i].flock:
			rank = i
	return rank

## Gains or loses followers. Returns a sentence when that changes the title, otherwise "".
func add_flock(n: int) -> String:
	var before := order_rank()
	s.cult.flock = clampi(flock() + n, 0, FLOCK_MAX)
	var now := order_rank()
	if now == before:
		return ""
	return (" They call you %s now." if now > before else " You are only %s now.") % ORDER[now].n

## A leader who skips a whole day loses a tenth of the followers at the end of it.
func _miss_sermon() -> String:
	if not leads() or flock() == 0 or int(s.day) - int(s.cult.last) <= 1:
		return ""
	var gone := ceili(flock() * 0.1)
	add_flock(-gone)
	return "No sermon yesterday. %d of your followers found another Machine." % gone

# ---------- the Loaded Die ----------
## Kept in the save as `den`: the day of the last game, how far ahead of the house the player is on it, and overall.
func count_bet(won: int) -> void:
	var d: Dictionary = s.get("den", {})
	var fresh_day: bool = int(d.get("day", 0)) != int(s.day)
	s["den"] = {"day": int(s.day), "ahead": won + (0 if fresh_day else int(d.get("ahead", 0))), "all": won + int(d.get("all", 0))}

func ahead_today() -> int:
	var d: Dictionary = s.get("den", {})
	return int(d.get("ahead", 0)) if int(d.get("day", 0)) == int(s.day) else 0

# ---------- businesses ----------
## Kept in the save as `biz`: the kind of business, the day it was bought and what it has brought in since.
func owns(kind: String) -> bool:
	return s.get("biz", {}).has(kind)

func buy(kind: String) -> void:
	s.cr -= Business.LIST[kind].price
	if not s.has("biz"):
		s.biz = {}
	s.biz[kind] = {"day": int(s.day), "got": 0}

## What all of them bring in together on one day.
func income() -> int:
	var sum := 0
	for k in Business.LIST:
		if owns(k):
			sum += int(Business.LIST[k].pay)
	return sum

## Midnight: the takings go straight to the account, wherever the owner is.
func _pay_out() -> String:
	var sum := income()
	if sum == 0:
		return ""
	for k in Business.LIST:
		if owns(k):
			s.biz[k].got = int(s.biz[k].got) + int(Business.LIST[k].pay)
	s.cr += sum
	return "Your business%s brought in %s¢." % ["es" if s.biz.size() > 1 else "", Business.money(sum)]

# ---------- the Chromewire ----------
## Kept in the save as `wire`: {day, open, root} for the Slums ("K"), the same for every other district under `in`, and `woke`, the districts
## the player has reached through the wire. day: of the last run there; open: the nodes that are open on it; root: whether its Root is cracked.
## Nodes close again at midnight, until the Root is cracked: then all but the vault stay open for good.
func _wire(d: String) -> Dictionary:
	var w: Dictionary = s.get("wire", {})
	return w if d == "K" else w.get("in", {}).get(d, {})

func cracked(d := "K") -> bool:
	return _wire(d).get("root", false)

func wired(node: String, d := "K") -> bool:
	if cracked(d) and node != "vault":
		return true
	var w := _wire(d)
	return int(w.get("day", 0)) == int(s.day) and node in w.get("open", [])

## Whether somebody with this much Tech gets through a firewall in a district. Whoever cracked the Root there gets through all of them.
func gets_past(level: int, d := "K") -> bool:
	return cracked(d) or int(floor(s.sk.tech)) >= level

## Whether the terminal of a district works: the first always does, the others once the player has come there through the wire.
func woken(d: String) -> bool:
	return d == "K" or d in s.get("wire", {}).get("woke", [])

func wake(d: String) -> void:
	if not woken(d):
		s.get_or_add("wire", {}).get_or_add("woke", []).append(d)

## Opens a node. `pay` and `keeps` are for a Root: what it pays once, and what stays for good. Returns what to say about the reward, or "".
func open_wire(node: String, d := "K", pay := 0, keeps := "") -> String:
	var w: Dictionary = s.get_or_add("wire", {})
	if d != "K":
		w = w.get_or_add("in", {}).get_or_add(d, {})
	if int(w.get("day", 0)) != int(s.day):
		w.day = int(s.day)
		w.open = []
	if not node in w.open:
		w.open.append(node)
	if node != "root" or w.get("root", false):
		return ""
	w.root = true
	s.cr += pay
	return " +%d¢. %s%s" % [pay, keeps, train("tech", 0.5)]

func bond(id: String) -> float:
	return s.rel.get(id, 0.0)

func friend(id: String) -> bool:
	return bond(id) >= 60.0

## How far a flirtation has come, 0 to 100. Older saves lack both keys.
func spark(id: String) -> float:
	return s.get("love", {}).get(id, 0.0)

func add_spark(id: String, n: float) -> void:
	if not s.has("love"):
		s.love = {}
	s.love[id] = clampf(spark(id) + n, 0.0, 100.0)

## The contact the player is together with, or "".
func partner() -> String:
	return s.get("with", "")

func mood() -> int:
	var t := 0.0
	for k in NEEDS:
		t += s[k]
	return int(round(t / 5.0))
