extends RefCounted
## The named members of The Last Order: who can be recruited in the streets, what they can do, and the errands they are sent on.
## Whoever wants another person, another errand, or other costs and rewards changes them here; everything else reads these lists.
##
## Everything lives in the save under `cult`, and saves from before build 30 lack all of it:
##   crew:  id -> {xp, sulk (day on which they sulk), drill (day of the last practice), talk (day of the last chat)}
##   asked: id -> day on which they last said "not today"
##   out:   [{m (errand), who (ids), until (minutes since day 0), odds}], back: [{m, who, good, part}] with a report to hear
##   sent:  errand -> day it was last sent, parts: the pieces of the Machine that were found, bowl: day of the last bowl from it

const SKILLS := {"voice": "Voice", "legs": "Legs", "hands": "Hands", "nerve": "Nerve"}
## How many members there is room for, by title (see ORDER in state.gd).
const ROOM := [3, 6, 10]
const STAR := 4 # practice points for one star
const STARS := 3
const AT_ONCE := 3 # errands

## `likes` is what wins them over: a bowl, a joke or somebody who listens. `hi` gives it away. `yes` and `no` are the answers.
const PEOPLE := {
	"gus": {"n": "Gus", "role": "vending machine whisperer", "model": "crowd_d", "j": "6e6a28", "x": -92, "z": 121, "does": "Look around", "likes": "listen", "skill": {"voice": 1, "legs": 1, "hands": 3, "nerve": 2},
		"hi": "Machines talk to me all day. Nobody ever asks what they say.",
		"yes": "You really want to know? The blue one is lonely. I am coming with you.", "no": "Kind of you. But nobody has asked about the machines yet.",
		"chat": ["The soda machine on the corner sends its regards.", "I fixed the pot. It was not broken. Now it is better."]},
	"olga": {"n": "Olga", "role": "retired crane driver", "model": "crowd_e", "j": "d0962a", "x": 55, "z": 148, "does": "Look around", "likes": "bowl", "skill": {"voice": 1, "legs": 1, "hands": 3, "nerve": 2},
		"hi": "Forty years up in a crane with a cold sandwich. Cold, every day.",
		"yes": "It is hot. It is actually hot. Where do I sign?", "no": "Nice words. My stomach heard none of them.",
		"chat": ["From up there everybody looks like a noodle.", "I lift with the knees. The crane had no knees."]},
	"pip": {"n": "Pip", "role": "retired mime", "model": "crowd_l", "j": "8e3a6c", "x": -160, "z": 54, "does": "Talk with gestures", "likes": "listen", "skill": {"voice": 3, "legs": 1, "hands": 1, "nerve": 2},
		"hi": "Eleven years without a word. I have so much to say. Have you got a minute?",
		"yes": "And that was only the first year! You are a wonderful audience. I will come along.", "no": "Lovely, but I was in the middle of a sentence.",
		"chat": ["The box was never there, you know. It was the hardest part.", "I talk in my sleep now. In full sentences."]},
	"lottie": {"n": "Lottie", "role": "courier, fired for being early", "model": "crowd_f", "j": "b83a28", "x": 11, "z": 8, "does": "Texting", "likes": "joke", "skill": {"voice": 1, "legs": 3, "hands": 2, "nerve": 1},
		"hi": "I deliver before people order. They call that burglary. Go on, make me laugh.",
		"yes": "The dishwasher! Ha! Good. I am already on my way there.", "no": "Too slow, and not funny. I can only wait for one of those.",
		"chat": ["I was here yesterday. For today.", "Slow down? That is a word for soup."]},
	"duke": {"n": "Duke", "role": "boxer who knits", "model": "crowd_g", "j": "7a2a2a", "x": 128, "z": 25, "does": "Look around", "likes": "bowl", "skill": {"voice": 1, "legs": 1, "hands": 2, "nerve": 3},
		"hi": "Twelve rounds, three scarves, and no lunch.",
		"yes": "Good broth. You all get a hat.", "no": "Mm. Hard to think about that before lunch.",
		"chat": ["Knit one, purl one, duck.", "Nobody laughs at the hats. Nobody has tried."]},
	"tilda": {"n": "Tilda", "role": "noodle critic", "model": "crowd_m", "j": "4d46a0", "x": -120, "z": -71, "does": "Phone call", "likes": "joke", "skill": {"voice": 2, "legs": 1, "hands": 1, "nerve": 3},
		"hi": "I have given nine hundred bowls zero stars. I have not smiled since the third.",
		"yes": "I smiled. Half a star. I shall join, to complain from inside.", "no": "Please, no soup. That is my work. I was hoping to forget it for a minute.",
		"chat": ["Your pulpit wobbles. I like that about it.", "One star. That is the best I have ever given."]},
	"quill": {"n": "Quill", "role": "poet of parking tickets", "model": "crowd_c", "j": "383c50", "x": -160, "z": -135, "does": "Talk with gestures", "likes": "listen", "skill": {"voice": 3, "legs": 2, "hands": 1, "nerve": 1},
		"hi": "I have written an ode to a wheel clamp. It has forty verses. People tend to leave.",
		"yes": "You stayed for all forty. Nobody stays for the exhaust pipe. I am yours.", "no": "Very nice. It does not rhyme with clamp, though.",
		"chat": ["Roses are red, your meter has run.", "I am working on a hymn. It has a barcode in it."]},
	"fenn": {"n": "Fenn", "role": "lift inspector", "model": "crowd_j", "j": "22707f", "x": -25, "z": -111, "does": "Texting", "likes": "joke", "skill": {"voice": 2, "legs": 2, "hands": 2, "nerve": 1},
		"hi": "I inspect lifts. It has its ups and downs. That is the only joke we are allowed.",
		"yes": "I may not laugh on duty. So I resign.", "no": "Thank you. That will need a form. Everything here needs a form.",
		"chat": ["Your stairs are excellent. Nothing can go wrong with stairs.", "I signed off the ladder. It made me emotional."]},
	"marlo": {"n": "Marlo", "role": "night guard who cannot sleep", "model": "crowd_p", "j": "2a4a6a", "x": -120, "z": -39, "does": "Look around", "likes": "listen", "skill": {"voice": 1, "legs": 2, "hands": 1, "nerve": 3},
		"hi": "I guard an empty car park. It is very quiet. I would like it to be less quiet.",
		"yes": "Do you know, I feel a yawn coming. The first in years. I am in.", "no": "That was over quickly. The night is not.",
		"chat": ["I counted the noodles. Then I counted them back.", "I slept twenty minutes. In a row!"]},
	"basil": {"n": "Basil", "role": "gardener of stolen herbs", "model": "crowd_i", "j": "5a8a4a", "x": 145, "z": -124, "does": "Look around", "likes": "bowl", "skill": {"voice": 1, "legs": 3, "hands": 2, "nerve": 1},
		"hi": "I grow coriander behind a camera. I have the herbs. I never have the soup.",
		"yes": "It needs coriander. I shall come and see to that personally.", "no": "Charming. But you cannot put coriander on it.",
		"chat": ["The basil is mine. No relation.", "I ran from a drone today. It wanted the recipe."]},
}
## How somebody can be approached: what it costs in credits and minutes.
const PITCHES := {
	"bowl": {"label": "Offer a warm bowl", "info": "Nothing opens a conversation like broth", "cost": 15, "mins": 20},
	"joke": {"label": "Tell the one about the dishwasher", "info": "It is a long one, but the ending is good", "cost": 0, "mins": 10},
	"listen": {"label": "Just listen for a while", "info": "Takes 45 minutes. You say nothing at all", "cost": 0, "mins": 45},
}

## `crew` people who are good at `skill` go out for `hours`. `hard` is 1 to 3. `rank` is the title it takes. If it goes well it brings `pay`,
## `flock` followers and perhaps a part of the Machine; if not, only `bad_pay`, and whoever went sulks for the rest of the day.
const ERRANDS := {
	"hats": {"n": "Hand out paper hats", "skill": "voice", "hard": 1, "crew": 1, "hours": 3, "cost": 0, "rank": 0, "pay": 0, "flock": 4, "bad_pay": 0,
		"what": "Hats folded from old order slips, for anybody who stands still.",
		"good": "The whole tram wore them. The driver too.", "bad": "It rained. They came back with two hundred wet hats and wore all of them."},
	"night": {"n": "Bring soup to the night shift", "skill": "legs", "hard": 1, "crew": 1, "hours": 4, "cost": 20, "rank": 0, "pay": 95, "flock": 0, "bad_pay": 20,
		"what": "Forty analysts at Helix have not seen a vegetable since spring.",
		"good": "It arrived hot. Somebody in accounts wept into it.", "bad": "Wrong floor. The soup was accepted by a meeting, and is now a project."},
	"song": {"n": "Sing outside Afterglow", "skill": "voice", "hard": 2, "crew": 1, "hours": 4, "cost": 0, "rank": 0, "pay": 75, "flock": 1, "bad_pay": 15,
		"what": "The hymn of the forty years, with a bucket for coins.",
		"good": "The queue sang along. The bouncer did the low part.", "bad": "They were paid to stop. It was not a lot, but it was sincere."},
	"queue": {"n": "Queue for nothing", "skill": "nerve", "hard": 2, "crew": 1, "hours": 6, "cost": 0, "rank": 0, "pay": 0, "flock": 6, "bad_pay": 10,
		"what": "Stand in line in front of a wall until others join in. Then bring them along.",
		"good": "By noon it went round the block. Nobody asked what for. Now they are here.", "bad": "It turned out to be a real queue. They bought a toaster."},
	"roof": {"n": "Mend the roof of the shrine", "skill": "hands", "hard": 2, "crew": 2, "hours": 5, "cost": 30, "rank": 0, "pay": 60, "flock": 4, "bad_pay": 0,
		"what": "Four hundred candles, and a drip above each of them.",
		"good": "Dry for the first time in years. The candles look surprised.", "bad": "The hole is now somewhere else. It is a nicer hole."},
	"part": {"n": "Look for a part of the Machine", "skill": "hands", "hard": 2, "crew": 2, "hours": 10, "cost": 60, "rank": 0, "pay": 0, "flock": 1, "bad_pay": 25,
		"what": "Six pieces of its little sister are out there, in shops, on shelves and under tables.",
		"good": "They found it, and polished it all the way home.", "bad": "It was a dishwasher. A fine one. They sold it."},
	"ladle": {"n": "Ask Helix for the spare ladle", "skill": "nerve", "hard": 3, "crew": 2, "hours": 8, "cost": 40, "rank": 1, "pay": 240, "flock": 2, "bad_pay": 0,
		"what": "The last leader took it along to a desk job. It is listed there as an asset.",
		"good": "Helix paid them to take it away. It was making the asset list sad.", "bad": "They were given a form to ask for the form. They are number 9,004."},
	"relay": {"n": "Run the great noodle relay", "skill": "legs", "hard": 2, "crew": 3, "hours": 8, "cost": 80, "rank": 1, "pay": 300, "flock": 6, "bad_pay": 40,
		"what": "One noodle, unbroken, from the Docks to the Lantern Quarter.",
		"good": "It held! Three districts cheered a noodle.", "bad": "It snapped at the metro. The crowd ate the evidence and tipped."},
}
const PARTS := {"eye": "The left eye", "arm": "The serving arm", "bell": "The order bell", "pot": "The small pot", "chest": "The chest plate", "heart": "The warm heart"}

static func _cult(s: Dictionary) -> Dictionary:
	return s.get("cult", {})

static func now(s: Dictionary) -> float:
	return int(s.day) * 1440.0 + float(s.min)

static func crew(s: Dictionary) -> Array:
	return PEOPLE.keys().filter(func(id): return _cult(s).get("crew", {}).has(id))

static func member(s: Dictionary, id: String) -> Dictionary:
	return _cult(s).get("crew", {}).get(id, {})

static func has(s: Dictionary, id: String) -> bool:
	return not member(s, id).is_empty()

static func errands(s: Dictionary) -> Array:
	return _cult(s).get("out", [])

static func reports(s: Dictionary) -> Array:
	return _cult(s).get("back", [])

static func parts(s: Dictionary) -> Array:
	return _cult(s).get("parts", [])

static func whole(s: Dictionary) -> bool:
	return parts(s).size() >= PARTS.size()

static func away(s: Dictionary, id: String) -> bool:
	return errands(s).any(func(e): return id in e.who)

static func home(s: Dictionary) -> Array:
	return crew(s).filter(func(id): return not away(s, id))

static func sulks(s: Dictionary, id: String) -> bool:
	return int(member(s, id).get("sulk", 0)) >= int(s.day)

## Who can be sent somewhere.
static func ready(s: Dictionary) -> Array:
	return home(s).filter(func(id): return not sulks(s, id))

static func stars(s: Dictionary, id: String) -> int:
	return mini(int(member(s, id).get("xp", 0)) / STAR, STARS)

static func practise(s: Dictionary, id: String, n: int) -> bool:
	var had := stars(s, id)
	member(s, id).xp = int(member(s, id).get("xp", 0)) + n
	return stars(s, id) > had

static func names(ids: Array) -> String:
	var all := ids.map(func(id): return PEOPLE[id].n)
	return all[0] if all.size() == 1 else "%s and %s" % [", ".join(all.slice(0, -1)), all[-1]]

## How likely an errand is to go well: the average of the team, and how hard it is.
static func odds(s: Dictionary, m: String, who: Array) -> float:
	if who.is_empty():
		return 0.0
	var sum := 0.0
	for id in who:
		sum += PEOPLE[id].skill[ERRANDS[m].skill] + stars(s, id)
	return clampf(0.5 + 0.15 * (sum / who.size() - ERRANDS[m].hard), 0.1, 0.95)

## The best team among those who are free.
static func best(s: Dictionary, m: String) -> Array:
	var all := ready(s)
	all.sort_custom(func(a, b): return odds(s, m, [a]) > odds(s, m, [b]))
	return all.slice(0, ERRANDS[m].crew)

static func welcome(s: Dictionary, id: String) -> void:
	s.cult.get_or_add("crew", {})[id] = {"xp": 0}

static func say_no(s: Dictionary, id: String) -> void:
	s.cult.get_or_add("asked", {})[id] = int(s.day)

static func asked_today(s: Dictionary, id: String) -> bool:
	return int(_cult(s).get("asked", {}).get(id, 0)) == int(s.day)

static func sent_today(s: Dictionary, m: String) -> bool:
	return int(_cult(s).get("sent", {}).get(m, 0)) == int(s.day)

static func send(s: Dictionary, m: String, who: Array) -> void:
	s.cr -= ERRANDS[m].cost
	s.cult.get_or_add("sent", {})[m] = int(s.day)
	s.cult.get_or_add("out", []).append({"m": m, "who": who.duplicate(), "until": now(s) + ERRANDS[m].hours * 60.0, "odds": odds(s, m, who)})

## Lets everybody whose time is up come home. Returns a sentence about it, or "".
static func come_home(s: Dictionary) -> String:
	var out := errands(s)
	if out.is_empty():
		return ""
	var done := out.filter(func(e): return float(e.until) <= now(s))
	if done.is_empty():
		return ""
	s.cult.out = out.filter(func(e): return float(e.until) > now(s))
	var who := []
	for e in done:
		s.cult.get_or_add("back", []).append({"m": e.m, "who": e.who, "good": randf() < float(e.odds)})
		who.append_array(e.who)
	return "%s %s back at The Last Order with a report." % [names(who), "is" if who.size() == 1 else "are"]

## A part that is still missing, or "".
static func missing(s: Dictionary) -> String:
	var left := PARTS.keys().filter(func(p): return not p in parts(s))
	return "" if left.is_empty() else left.pick_random()
