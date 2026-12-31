extends RefCounted
## Menu contents for each venue and contact. Returns plain dictionaries for the UI to draw.

const City = preload("res://scripts/city.gd")
const State = preload("res://scripts/state.gd")
const Scenes = preload("res://scripts/scenes.gd")
const Romance = preload("res://scripts/romance.gd")

const Districts = preload("res://scripts/districts.gd")
const Business = preload("res://scripts/business.gd")
const Gambling = preload("res://scripts/gambling.gd")
const Order = preload("res://scripts/order.gd")
const Desk = preload("res://scripts/order_desk.gd")
const ABOUT := {
	"C": "The big square and the ripperdoc.", "R": "Afterglow, lounges, hotels and a den with no licence.", "K": "Shacks, the Data Den and the best soup in the city.",
	"L": "Noodles 24/7, shrines, market stalls and the Last Machine.", "H": "Helix Corp, clean pavements, many cameras.", "G": "Skyline Loft, greenhouses and the last real trees.",
	"S": "Iron Grid Gym, furnaces and warm ash.", "Q": "Your Home Pod, Dash Couriers, cranes and black water.",
}

## d is the district they are the local of; the five without one stand near a venue. hang is what you do together there.
const NPCS := [
	{"id": "jinx", "does": "Look around", "n": "Jinx", "role": "noodle cook", "j": "e08a1f", "h": "d92b77", "x": -76, "z": -108, "perk": "Noodles cost half.", "lines": ["Real pork? In this economy? Sit down.", "My broth is older than your implants.", "You look thin. Eat something, then talk."]},
	{"id": "dex", "does": "Phone call", "n": "Dex", "role": "courier", "j": "b83a28", "h": "1f9a90", "x": 76, "z": 132, "perk": "Deliveries pay 30% more.", "lines": ["Never take the north road in the rain.", "Fastest legs in the sector. Ask anyone.", "I once delivered a live eel. Do not ask."]},
	{"id": "mara", "does": "Texting", "n": "Mara", "role": "ripperdoc", "j": "5a3fc4", "h": "b01a16", "x": 48, "z": -28, "perk": "Cyberware is 25% off.", "lines": ["Chrome is easy. Keeping yourself is the trick.", "Hold still. Old habit, sorry.", "I fix people. Some of them even pay."]},
	{"id": "kaz", "does": "Texting", "n": "Kaz", "role": "netrunner", "j": "1c8a4a", "h": "3fd070", "x": -76, "z": 134, "perk": "One free mistake on each netrun.", "lines": ["Corp firewalls hum. You can hear it.", "Trust the pattern, not your gut.", "I have not seen daylight since Tuesday."]},
	{"id": "vee", "does": "Groove", "n": "Vee", "role": "singer", "j": "a01f68", "h": "e0a030", "x": -125, "z": 52, "perk": "Afterglow drinks are free.", "lines": ["I wrote a song about rent. It is very sad.", "Come to the late set. It is better.", "This city eats quiet people. Be loud."]},
	{"id": "bruno", "d": "R", "does": "Look around", "n": "Bruno", "role": "doorman", "j": "6a1430", "h": "17131a", "x": -106, "z": 10, "perk": "Bars, lounges, karaoke and hotels cost half.", "hang": "You walk the red arches, and nobody makes either of you queue.", "lines": ["I do not throw people out. I help them leave.", "You are on the list. I just wrote it.", "Everyone is polite to a door that can talk."]},
	{"id": "nan", "d": "K", "does": "Look around", "n": "Nan", "role": "soup cook", "j": "b06a24", "h": "d8d4d0", "x": -160, "z": 122, "perk": "Soup in the slums is a full meal.", "hang": "You peel turnips on an upturned crate and hear who married whom.", "lines": ["You are thin. Do not argue, sit.", "I had a flat with a lift once. The lift was the best part.", "They cut the water, so we learned to catch rain."]},
	{"id": "sora", "d": "L", "does": "Look around", "n": "Sora", "role": "shrine keeper", "j": "c8641e", "h": "1a1618", "x": -168, "z": -70, "perk": "Candles and incense are free and calm you twice as much.", "hang": "You relight the candles that the rain put out, all four hundred.", "lines": ["It served noodles for forty years. I have managed three.", "People pray for money. The Machine only ever took coins.", "Listen. Under the rain. It is still humming."]},
	{"id": "iris", "d": "H", "does": "Phone call", "n": "Iris", "role": "Helix analyst", "j": "a9b8c8", "h": "cfe6f4", "x": 10, "z": -105, "perk": "Helix shifts pay 15% more.", "hang": "You find the one bench here that no camera can see.", "lines": ["Smile. The second camera likes it.", "I wrote the report on this conversation yesterday.", "My flat has a window. I am told that is a benefit."]},
	{"id": "linden", "d": "G", "does": "Look around", "n": "Linden", "role": "grower", "j": "7f9a52", "h": "8a6a42", "x": 135, "z": -75, "perk": "Vertical farms feed you for free.", "hang": "You water the last oak and give it all the news.", "lines": ["That one is a tree. Most people ask.", "Talk to them. They are better company than the lift.", "I found a worm today. A real one!"]},
	{"id": "ada", "d": "S", "does": "Texting", "n": "Ada", "role": "welder", "j": "a8481e", "h": "a83a1c", "x": 111, "z": 54, "perk": "Scrap pays double, and workshops teach you twice as much.", "hang": "You watch the evening pour from the gantry with your boots smoking.", "lines": ["If it glows, do not lick it.", "Half this city is holding because I was in a good mood.", "Ash is just snow with a job."]},
	{"id": "tomas", "d": "Q", "does": "Look around", "n": "Tomas", "role": "fisher", "j": "d0962a", "h": "c8c4bc", "x": 43, "z": 129, "perk": "Fish bite more than twice as often.", "hang": "You row out past the buoys and catch a boot, then its brother.", "lines": ["She has been moored there nine years. The captain still waves.", "The trick is to want the fish less than it wants the bait.", "I have seen the sea with nothing in it. Quiet. You would like it."]},
]

var main
var st: State
var desk: Desk

func _init(m, state: State) -> void:
	main = m
	st = state
	desk = Desk.new(m, state)

func menu(key: String) -> Dictionary:
	return call("_" + key)

## Only the menu entries that belong to one spot in a room; no picks means all of them.
func station(key: String, picks: Array) -> Dictionary:
	if picks == WIRE_PICK:
		return chromewire()
	if key == "cloister":
		return _acted(desk.spot(picks[0]))
	var m := _acted(menu(key) if City.PLACES.has(key) else room(key))
	if picks:
		m.acts = m.acts.filter(func(a): return picks.any(func(p): return a.label.begins_with(p)))
	if main.room and OUT.has(key) and key != "loft" and not main.room.booth.is_empty() and not "Tip" in picks:
		m.acts.append(_a("Call someone to join you", "An evening at a table with a friend", func(): main.ui.open_sheet(company.bind(key))))
	if m.acts.is_empty():
		m.text = "Your rent is paid up. The panel glows green."
	return m

## Gives the entries of a menu the scenes that go with them.
func _acted(m: Dictionary) -> Dictionary:
	for a in m.acts:
		var scene := Scenes.pick(a.label)
		if scene and not a.has("scene"):
			a.scene = scene
	return m

## Small things to do in the buildings that are not venues. Never better value than the venues.
func room(key: String) -> Dictionary:
	if Business.LIST.has(key):
		return _business(key)
	var half := 0.5 if st.friend("bruno") else 1.0
	match key:
		"store":
			return {"title": "Minimart", "text": "Everything is shrink-wrapped, including the fruit.", "acts": [
				_act("Hot snack", "Some food", 14, 10, {"food": 22}, "It was warm, at least."),
				_act("Canned coffee", "A little energy", 9, 5, {"energy": 8}, "It tastes of the can.")]}
		"pawn":
			return {"title": "Pawn shop", "text": "Every shelf is somebody's bad month.", "acts": [
				_act("Browse and haggle", "Fun and some company", 0, 45, {"fun": 8, "social": 5}, "You talk the price down, then remember you do not need a third arm.")]}
		"pharmacy":
			return {"title": "Pharmacy", "text": "The pharmacist reads your face before your chip.", "acts": [
				_act("Stim patch", "Quick energy", 35, 5, {"energy": 22}, "Your eyelids snap open."),
				_act("Cleansing wipes", "Some hygiene", 10, 10, {"clean": 22}, "Lemon, allegedly.")]}
		"lounge":
			return {"title": "Lounge", "text": "Velvet, low light, and a song that knows what you did.", "acts": [
				_act("Order a cocktail", "Fun and social", int(22 * half), 45, {"fun": 16, "social": 12}, "The singer holds the last note until the ice melts.")]}
		"order":
			return _order()
		"bones":
			at_table = ""
			return _bones()
		"revue":
			return {"title": "Velvet Circuit", "text": "A live show in evening dress: three dancers, one singer and far too many light bulbs.", "acts": [
				_act("Watch the show", "A lot of fun and some company", int(26 * half), 45, {"fun": 26, "social": 8}, "The kick line lands on the last beat, and the whole room is on its feet."),
				_act("Order a cocktail", "Fun and social", int(22 * half), 30, {"fun": 12, "social": 12}, "It is called a Short Circuit. It is accurate."),
				_act("Tip the dancers", "Social", 10, 5, {"social": 8, "fun": 3}, "A bow, just for you. The band plays you back to your table.")]}
		"hotel":
			return {"title": "Hotel by the hour", "text": "Themed rooms, clean sheets. The clerk never looks up.", "acts": [
				_act("Rent a quiet room for 3 hours", "Sleep, a shower and no questions", int(38 * half), 180, {"energy": 38, "clean": 30}, "You had the Deep Sea room. The ceiling had whales on it.", "", true),
				_till_morning("Rent the room till morning", "rent", 11.0 * half, 12.5, 0.0, 30.0, "The whales swam until seven. Then the lights came on.")]}
		"karaoke":
			return {"title": "Karaoke", "text": "Six songs in the machine. Five are about rain.", "acts": [
				_act("Sing with strangers", "Social and fun", int(16 * half), 50, {"social": 16, "fun": 12}, "You were terrible. They want an encore.")]}
		"shack":
			return {"title": "Somebody's home", "text": "The whole house is one room, and you are already invited to sit.", "acts": [
				_act("Share a pot of soup", "Food and social", 0, 50, {"food": 45 if st.friend("nan") else 10, "social": 10}, "Mostly water, partly cabbage, entirely kind.")]}
		"bar":
			return {"title": "Dive bar", "text": "Nobody here asks what you do.", "acts": [
				_act("Have a drink", "Social and fun", int(15 * half), 45, {"social": 14, "fun": 9}, "The stranger beside you has a theory about the rain.")]}
		"capsules":
			return {"title": "Capsule hotel", "text": "One metre by two, and a curtain.", "acts": [
				_act("Sleep 3 hours", "Some energy", 22, 180, {"energy": 34}, "Someone snored in stereo.", "", true),
				_till_morning("Sleep till morning", "rent", 6.0, 11.25, 0.0, 0.0, "Seven o'clock. All the pods hiss open at once.")]}
		"arcade":
			return {"title": "Arcade", "text": "Forty cabinets, thirty-one of them working.", "acts": [
				_act("Play for a while", "Fun", 10, 45, {"fun": 20}, "New high score. The old one was also yours.")]}
		"laundry":
			return {"title": "Laundromat", "text": "The warmest room on the block.", "acts": [
				_act("Wash your clothes", "Hygiene", 12, 40, {"clean": 30}, "Everything came out slightly pink.")]}
		"flat":
			return {"title": "Shared flat", "text": "The kettle is already on.", "acts": [
				_act("Share a pot of tea", "Social", 0, 45, {"social": 14}, "You hear all about the lift, the landlord and the lift again.")]}
		"lobby":
			return {"title": "Corporate lobby", "text": "The next free appointment is in eleven weeks.", "acts": [
				_act("Sit in the clean air", "A short rest", 0, 45, {"energy": 6, "fun": -3}, "Security lets you stay for exactly 45 minutes.")]}
		"servers":
			return {"title": "Server floor", "text": "Ten thousand fans, one tired technician.", "acts": [
				_act("Doze in the warm aisle", "A little energy", 0, 60, {"energy": 11}, "You dream in green text.")]}
		"workshop":
			return {"title": "Workshop", "text": "Something on the bench is still twitching.", "acts": [
				_a("Lend a hand for an hour", "Tech +, costs energy", _tinker, "Too tired" if st.s.energy < 15 else "")]}
		"warehouse":
			return {"title": "Warehouse", "text": "The robots are on strike, or broken. Nobody has checked.", "acts": [
				_a("Shift crates for an hour", "Earns 12¢, costs energy", _haul, "Too tired" if st.s.energy < 20 else "")]}
		"farm":
			return {"title": "Vertical farm", "text": "It smells like rain used to, they say.", "acts": [
				_act("Eat a real tomato", "Food and mood", 0 if st.friend("linden") else 20, 10, {"food": 18, "fun": 9}, "You close your eyes for that one.")]}
	return {"title": "Shrine of the Last Machine", "text": "It served noodles for forty years and never lied.", "acts": [
		_act("Light incense", "Calm", 0 if st.friend("sora") else 5, 20, {"fun": 20 if st.friend("sora") else 10, "social": 4}, "The smoke curls. The robot's eyes flicker, or it was the candles.")]}

# ---------- the Loaded Die ----------
const Tables := preload("res://scripts/tables.gd")
const TABLES := {
	"cards": ["Twenty-one", "Even money, or 3 to 2 for an ace and a ten"], "liar": ["Liar's dice", "A win pays 1.9 times the stake"],
	"cups": ["Three cups", "1.2 to 5 times the stake, if your eyes are quick"], "rats": ["Bet on the rats", "2.5 to 11 times the stake"]}
## The game that was played last, so that its own table comes up again afterwards.
var at_table := ""

func _bones() -> Dictionary:
	var acts := []
	var ahead := st.ahead_today()
	var why := "They have seen enough of you for today" if ahead >= Gambling.ENOUGH else ("Too tired to count" if st.s.energy < 6 else "")
	for k in TABLES:
		if at_table in ["", k]:
			for stake in Gambling.STAKES:
				acts.append(_a("%s  ·  %d¢" % [TABLES[k][0], stake], TABLES[k][1], _sit_down.bind(k, stake), why if why else _need(stake)))
	return {"title": "The Loaded Die", "text": "No licence, no windows, no receipts. The house keeps a little of everything, and shows you the door for the day once you are %d¢ ahead.%s" % [Gambling.ENOUGH,
		" Today you are %d¢ %s." % [absi(ahead), "ahead" if ahead > 0 else "behind"] if ahead else ""], "acts": acts}

func _sit_down(what: String, stake: int) -> void:
	at_table = what
	main.start_game("%s:%d" % [what, stake])

# ---------- businesses ----------
## What each of them offers to whoever walks in: label, what it does, price, minutes, needs and the words after it.
## Owners do not pay. The counterpart of these is LIST in business.gd.
const SERVES := {
	"radio": ["The whole city hears whoever sits down here. Most of it is asleep.", "Say a few words on air", "Social and fun", 12, 30, {"social": 14, "fun": 8}, "Somebody calls in to say you have a face for radio. They mean it kindly."],
	"casino": ["No clocks, no windows, and a carpet that hides everything.", "Pull the lever", "Fun, and now and then 120¢", 20, 15, {"fun": 10}, ""],
	"water": ["Eleven filters between the river and the glass. The twelfth is prayer.", "Drink a glass of clean water", "Some food and energy, and it tastes of nothing at all", 4, 5, {"food": 6, "energy": 6}, "Cold, clear, and not one colour in it."],
	"tea": ["Shoes stay on, voices stay down. The moon in the wall never sets.", "Take tea under the moon", "Calm and company", 18, 45, {"fun": 14, "social": 10, "energy": 5}, "Nobody says a word for a whole cup. It is the best talk you had all week."],
	"dream": ["Lie down and choose. The sea is popular. So is having no landlord.", "Dream for an hour", "A lot of fun and some energy", 45, 60, {"fun": 30, "energy": 14}, "You had a garden, and all the time in the world. Some of it is still there."],
	"hive": ["The bees are machines. The honey is not. Nobody asks them how.", "Drink warm honey milk", "Food and mood", 16, 15, {"food": 16, "fun": 9}, "It tastes the way the old films look."],
	"forge": ["Dead robots go in at the back. Railings, pans and new robots come out at the front.", "Watch a pour", "Fun, and it is warm", 0, 20, {"fun": 9, "energy": 3}, "Two tonnes of somebody's housekeeper turn into light, and then into a bridge."],
	"lobster": ["They were bred for the towers uptown. They never stop looking at you.", "Eat a grilled skewer", "A good meal", 26, 20, {"food": 34, "fun": 6}, "Butter, smoke and a little seawater. You do not look at the tanks."],
}

func _business(key: String) -> Dictionary:
	var b: Dictionary = Business.LIST[key]
	var o: Array = SERVES[key]
	var mine: bool = st.owns(key)
	var serve := _act(o[1], o[2], 0 if mine else o[3], o[4], o[5], o[6])
	if key == "casino" and not mine:
		serve.run = _lever.bind(o[3], o[4], o[5])
	if mine:
		if key == "casino":
			serve.info = "Fun. The house does not play for its own money"
			serve.run = _do.bind(0, o[4], o[5], "Three sevens. You congratulate yourself and keep the change.", false)
		var kept: Dictionary = st.s.biz[key]
		return {"title": Business.title(key), "text": "This place is yours since day %d. It pays %d¢ every midnight, straight to your account, and has brought in %s¢ so far." % [int(kept.day), b.pay, Business.money(int(kept.got))], "acts": [
			serve, _a("Go through the books", "Everything you own in Lumina Nova", func(): main.ui.open_sheet(holdings))]}
	return {"title": Business.title(key), "text": o[0] + " For sale: %s¢. It brings in %d¢ a day without you lifting a finger." % [Business.money(b.price), b.pay], "acts": [
		serve, _a("Buy the place  ·  %s¢" % Business.money(b.price), "%d¢ every midnight, for good" % b.pay, _buy_business.bind(key), "Clear your back rent first" if st.s.debt > 0 else _need(b.price))]}

func _buy_business(key: String) -> String:
	st.buy(key)
	var left: int = Business.LIST.size() - st.s.biz.size()
	main.move_in.call_deferred("%s is yours. It pays %d¢ every midnight.%s" % [Business.title(key), Business.LIST[key].pay, "" if left else " There is not a district left without your name in it."])
	return ""

## One in seven pulls pays, so the house keeps a little of every stake.
func _lever(cost: int, mins: float, fx: Dictionary) -> String:
	_do(cost, mins, fx, "", false)
	var faces := _drawn if _drawn else draw_lever()
	_drawn = []
	if faces == [0, 0, 0]:
		st.s.cr += 120
		return "Seven. Seven. Seven. The machine coughs up 120¢, and a bell tells everybody."
	var said := ", ".join(faces.map(func(i): return Tables.Strip.NAMES[i])).capitalize().to_lower()
	return "%s. %s" % [said.left(1).to_upper() + said.substr(1), "Almost." if faces[0] == 0 and faces[1] == 0 else ["Nothing.", "The machine says thank you.", "Somebody must have won here once.", "It was close, says the machine."].pick_random()]

var _drawn := []

## Decides what the reels will show, before they turn. The owner of the place always sees three sevens, and gets nothing for it.
func draw_lever() -> Array:
	_drawn = Tables.Slot.faces(st.owns("casino") or randf() < 1.0 / 7.0)
	return _drawn

## All the businesses, those the player owns and those still for sale, with district, price and income.
func holdings() -> Dictionary:
	var lines := []
	for id in Districts.LIST:
		for k in Business.LIST:
			var b: Dictionary = Business.LIST[k]
			if b.d == id:
				lines.append(("✔ %s, %s (%s): %d¢ a day, %s¢ so far" % [Business.title(k), b.what.to_lower(), Districts.LIST[id].n.capitalize(), b.pay, Business.money(int(st.s.biz[k].got))]) if st.owns(k)
					else "○ %s, %s (%s): %s¢, pays %d¢ a day" % [Business.title(k), b.what.to_lower(), Districts.LIST[id].n.capitalize(), Business.money(b.price), b.pay])
	return {"title": "Businesses", "wide": 640.0, "text": "%s\n\n%s" % ["Together yours bring in %s¢ a day, paid at midnight." % Business.money(st.income()) if st.income() else "None of them is yours yet. The gold ¢ on the map shows where they are.", "\n".join(lines)], "acts": []}

## The one thing to do outdoors in each district.
func sight(id: String) -> Dictionary:
	return _acted(_sight(id))

## What the machines on the street sell. Small, quick, and never better value than a proper meal or a night's sleep.
func vending(kind: String) -> Dictionary:
	var m := _machine(kind)
	if _wired_here("vend"):
		m.text = "The display says FREE, and then your handle. The Chromewire remembers you."
	return m

func _machine(kind: String) -> Dictionary:
	var pay := 0 if _wired_here("vend") else 1
	if kind == "food":
		return _acted({"title": "Hot bites", "text": "Open all night. It hums when you stand close. \"No refunds\" is painted on, twice.", "acts": [
			_act("Soy crisps", "A little food", 6 * pay, 5, {"food": 10, "fun": 2}, "Mostly air. The air was salty."),
			_act("Protein bar", "Some food, a little energy", 11 * pay, 5, {"food": 15, "energy": 3}, "Flavour: brown."),
			_act("Steamed bun", "More food, a little mood", 15 * pay, 5, {"food": 22, "fun": 3}, "Hot all the way through. Nobody knows how the machine does it.")]})
	return _acted({"title": "Cold drinks", "text": "Every can is lit like a jewel. The price goes up when it rains, or so people say.", "acts": [
		_act("Filtered water", "A sip of energy", 3 * pay, 5, {"energy": 2}, "Tastes of nothing. You pay for the nothing."),
		_act("Cherry soda", "A little mood", 6 * pay, 5, {"fun": 6}, "No cherry was involved."),
		_act("Iced coffee", "A little energy", 9 * pay, 5, {"energy": 8}, "Cold, sweet, and faintly electric."),
		_act("Volt tonic", "Energy, but it sits badly", 16 * pay, 5, {"energy": 14, "food": -4}, "You can hear the neon now.")]})

func _sight(id: String) -> Dictionary:
	match id:
		"R":
			return {"title": "The Heart", "text": "Three tonnes of neon. People leave wishes on the railing.", "acts": [
				_act("Leave a wish", "A little fun and social", 0, 30, {"fun": 6, "social": 6}, "You read a few of the others first. Everyone wants the same four things.")]}
		"K":
			return {"title": "Slum court", "text": "The hoop is a barrel ring. Nobody keeps score out loud.", "acts": [
				_a("Shoot some hoops", "Fun and Body +, costs energy", _hoops, "Too tired" if st.s.energy < 15 else "")]}
		"L":
			return {"title": "The Last Machine", "text": "It served noodles for forty years. They covered it in gold the week it stopped. Its followers meet across the road, at The Last Order" + (", and wait for you." if st.leads() else ". They need a leader."), "acts": [
				_act("Light a candle", "Calm", 0 if st.friend("sora") else 4, 20, {"fun": 18 if st.friend("sora") else 9, "social": 3}, "The candle joins a few thousand others.")]}
		"H":
			return {"title": "Helix garden", "text": "Still water and clipped trees. The benches are timed.", "acts": [
				_act("Sit by the pools", "A short rest", 0, 45, {"energy": 5, "fun": 4}, "It is so quiet that you can hear the cameras turn.")]}
		"G":
			return {"title": "Biodome", "text": "The last real trees in the sector. The air is wet and green.", "acts": [
				_act("Breathe at the vents", "Mood and a little energy", 0, 30, {"fun": 8, "energy": 3}, "For a minute the city smells like nothing at all.")]}
		"S":
			return {"title": "Slag channel", "text": "The heat reaches you before the light does.", "acts": [
				_a("Pick through the scrap", "Earns 20¢ to 36¢, costs energy" if st.friend("ada") else "Earns 10¢ to 18¢, costs energy", _scrap, "Too tired" if st.s.energy < 20 else "")]}
	return {"title": "The quay", "text": "Black water, dead slow. Something out there is blinking.", "acts": [
		_a("Fish for an hour", "Fun, and now and then a sale", _fish, "")]}

func _hoops() -> String:
	st.pass_time(45)
	st.add_need("energy", -9)
	st.add_need("clean", -6)
	st.add_need("fun", 13)
	st.add_need("social", 6)
	return "You lose to somebody half your size." + st.train("body", 0.08)

func _scrap() -> String:
	var got := randi_range(10, 18) * (2 if st.friend("ada") else 1)
	st.pass_time(60)
	st.add_need("energy", -13)
	st.add_need("clean", -14)
	st.s.cr += got
	return "Copper, mostly. The yard pays you %d¢." % got

func _fish() -> String:
	st.pass_time(60)
	st.add_need("fun", 8)
	if randf() < (0.8 if st.friend("tomas") else 0.35):
		st.s.cr += 20
		return "A fish with one eye too many. A cook buys it for 20¢."
	return "Nothing bites. It might be for the best."

## Metro: every district has a station. Costs a little money and time; the pass comes from seeing them all.
func fare() -> int:
	return 0 if seen_all() or _wired_here("metro") else 6

## Whether the player has opened this node of the Chromewire in the district they stand in.
func _wired_here(node: String) -> bool:
	var d := Districts.of(main.street_pos())
	return d in WireMap.CHAIN and WireMap.DISTRICTS[d].nodes.has(node) and st.wired(node, d)

func seen_all() -> bool:
	return Districts.LIST.keys().all(func(id): return st.s.get("seen", {}).has(id))

func metro(from: String) -> Dictionary:
	var acts := []
	var why := "No parcels on the metro. Dash Couriers signed something." if not st.s.job.is_empty() else _need(fare())
	for id in Districts.LIST:
		if id != from:
			var d: Dictionary = Districts.LIST[id]
			acts.append(_a("%s%s" % [d.n.capitalize(), "  ·  %d¢" % fare() if fare() else ""], ABOUT[id] + ("" if st.s.get("seen", {}).has(id) else "  (not visited yet)"), main.travel.bind(id), why))
	return {"title": "Metro: %s" % Districts.LIST[from].n.capitalize(), "text": "Next train in two minutes. It has said that for ten years. A ride takes about a quarter of an hour." + ((" Your pass is good for every line." if seen_all() else " The gate opens before you touch it. The Chromewire remembers you.") if fare() == 0 else ""), "acts": acts}

func _tinker() -> String:
	st.pass_time(60)
	st.add_need("energy", -8)
	return "You hold the torch and learn three new swear words." + st.train("tech", 0.2 if st.friend("ada") else 0.1)

func _haul() -> String:
	st.pass_time(60)
	st.add_need("energy", -14)
	st.s.cr += 12
	return "Twelve credits and a sore back."

func _need(cost: int) -> String:
	return "Not enough credits" if st.s.cr < cost else ""

func _a(label: String, info: String, run: Callable, why := "") -> Dictionary:
	return {"label": label, "info": info, "run": run, "why": why}

## A simple paid, timed action with fixed effects on needs.
func _act(label: String, info: String, cost: int, mins: float, fx: Dictionary, msg: String, why := "", sleeping := false) -> Dictionary:
	var l := label + ("  ·  %d¢" % cost if cost else "")
	return _a(l, info, _do.bind(cost, mins, fx, msg, sleeping), why if why else _need(cost))

## A night that ends at 7:00, however late it starts. Rest and mood grow with the hours; `price` is for one hour.
func _till_morning(label: String, scene: String, price: float, energy: float, fun: float, clean: float, msg: String, why := "") -> Dictionary:
	var mins := st.till_morning()
	var hours := mins / 60.0
	var fx := {"energy": energy * hours, "fun": minf(fun, fun * hours / 8.0), "clean": clean}
	if hours > 13.0:
		why = why if why else "From 18:00 on, to wake up at 7:00"
	elif hours < 0.5:
		why = why if why else "It is morning"
	var long := "%d h" % int(hours) + (" %d min" % int(fmod(mins, 60.0)) if int(fmod(mins, 60.0)) else "")
	var a := _act(label, "%s, up at 7:00. Energy +%d" % [long, mini(int(fx.energy), 100)], ceili(price * hours), mins, fx, msg, why, true)
	return a.merged({"scene": [scene, str(int(mins))]})

func _do(cost: int, mins: float, fx: Dictionary, msg: String, sleeping: bool) -> String:
	st.s.cr -= cost
	st.pass_time(mins, sleeping)
	for k in fx:
		st.add_need(k, fx[k])
	return msg

func _home() -> Dictionary:
	var locked := "Locked out" if st.s.debt > State.RENT else ""
	var acts := []
	if st.s.debt > 0:
		acts.append(_a("Pay rent  ·  %d¢" % int(st.s.debt), "Keeps the door unlocked", _pay_rent, _need(int(st.s.debt))))
	acts.append(_act("Sleep 8 hours", "Restores energy", 0, 480, {"energy": 90}, "You wake to rain on the window.", locked, true))
	acts.append(_till_morning("Sleep till morning", "sleep", 0.0, 11.25, 0.0, 0.0, "Seven o'clock. The city never stopped, but you did.", locked))
	acts.append(_act("Power nap, 2 hours", "Some energy", 0, 120, {"energy": 25}, "Better.", locked, true))
	acts.append(_act("Vapor shower", "Restores hygiene", 0, 30, {"clean": 80}, "Fresh. Smells faintly of ozone.", locked))
	acts.append(_act("Eat nutrient paste", "Cheap, joyless", 8, 20, {"food": 30, "fun": -6}, "It is technically food.", locked))
	return {"title": "Home Pod (sublet)" if st.s.loft else "Home Pod", "text": "The door lock is red. Clear your back rent to sleep here again." if locked else "Two metres by three. It is yours while the rent clears.", "acts": acts}

## What hangs in the wardrobe. Everything in it already belongs to the player.
func wardrobe() -> Dictionary:
	var top := State.worn(st.s, "top")
	var low := State.worn(st.s, "low")
	return {"title": "Wardrobe", "text": "One hanger that hums, and a mirror that cuts hair. Any top goes with any bottom.", "acts": [
		_a("Change your top", "Now: %s" % State.TOPS[top][0], _rail.bind("top")),
		_a("Change your bottoms", "Trousers, shorts and skirts. Now: %s" % State.LOWS[low][0], _rail.bind("low")),
		_a("Pick a whole outfit", "Eight that go together", _rail.bind("fit")),
		_a("Change the colour of your top", "Now: %s" % State.worn(st.s, "jk"), _rail.bind("jk")),
		_a("Change the colour of your bottoms", "Now: %s" % (State.worn(st.s, "lc") if State.worn(st.s, "lc") else OWN), _rail.bind("lc")),
		_a("Change your hairstyle", "%d styles. Now: %s" % [State.HAIRS.size(), State.HAIRS[State.worn(st.s, "hair")][0]], _rail.bind("hair")),
		_a("Change the colour of your hair", "Now: %s" % State.worn(st.s, "hc"), _rail.bind("hc"))]}

const OWN := "As it was made"
const RAILS := {"top": ["Tops", "Pick one and stand still."], "low": ["Bottoms", "Shoes are included. Nobody asks which shoes."], "fit": ["Outfits", "Head to toe, in one go."],
	"jk": ["Colour of your top", "The cloth is programmable. The harness is not."], "lc": ["Colour of your bottoms", "The cloth is programmable. The boots are not."],
	"hair": ["Hairstyles", "It grows as fast as it cuts."], "hc": ["Colour of your hair", "Down to the root, and it stays."]}

func _rail(part: String) -> void:
	main.ui.open_sheet(rail.bind(part))

## One rail of the wardrobe: all tops, all bottoms, whole outfits, hairstyles, or the colours of these.
func rail(part: String) -> Dictionary:
	var all: Dictionary = {"top": State.TOPS, "low": State.LOWS, "fit": State.FITS, "hair": State.HAIRS, "hc": State.DYES}.get(part, State.JACKETS)
	var acts := []
	for k in ([""] if part == "lc" else []) + all.keys():
		var on: bool = State.worn(st.s, part) == k if part != "fit" else State.worn(st.s, "top") == all[k][2] and State.worn(st.s, "low") == all[k][3]
		var dye := part in ["jk", "lc", "hc"]
		var a := _a(((k if k else OWN) if dye else all[k][0]) + ("  ✔" if on else ""), "" if dye else all[k][1], _wear.bind(part + ":" + k), "You have this on." if on else "")
		a.scene = ["wear", part + ":" + k]
		acts.append(a)
	acts.append(_a("Back to the wardrobe", "", func(): main.ui.open_sheet(wardrobe)))
	return {"title": RAILS[part][0], "text": RAILS[part][1], "acts": acts}

func _wear(what: String) -> String:
	main.wear(what)
	if what.begins_with("h"):
		return "The mirror hums, and it is done. No chair, no small talk."
	return "It fits. It always fits. That is the subscription."

func _pay_rent() -> String:
	st.s.cr -= int(st.s.debt)
	st.s.debt = 0
	return "Rent paid. The lock turns green."

func _noodle() -> Dictionary:
	var c := 0.0 if st.wired("kitchen", "L") else (0.5 if st.friend("jinx") else 1.0)
	return {"title": "Noodles 24/7", "text": "Steam, neon and one wobbly stool.", "acts": [
		_act("Synth ramen", "Food and a little mood", int(18 * c), 30, {"food": 45, "fun": 6}, "Hot and salty. Perfect."),
		_act("Deluxe bowl with real egg", "Big meal, big mood", int(45 * c), 45, {"food": 80, "fun": 16, "social": 5}, "A real egg. You tell nobody."),
		_act("Chat at the counter", "Social", 0, 45, {"social": 18, "fun": 6}, "You argue about which district has the worst rain."),
		_a("Work a cooking shift", _game("Minigame · 16¢ a bowl", "About 5 bowls, 80¢"), main.start_game.bind("cook"), "Too tired" if st.s.energy < 15 else ""),
	]}

func _club() -> Dictionary:
	var cost := 0 if st.friend("vee") or st.wired("guest", "R") else 30
	var night: bool = st.s.min >= 1140 or st.s.min < 240
	var shut := "" if night else "Closed until 19:00"
	return {"title": "Afterglow", "text": "The bass is in your teeth." if night else "Chairs are still up. Doors open 19:00 to 04:00.", "acts": [
		_a("Dance", _game("Rhythm minigame · fun, tips, charm", "Fun, some tips, charm"), main.start_game.bind("dance"), shut if shut else ("Too tired" if st.s.energy < 10 else "")),
		_a("Work the room" + ("  ·  %d¢" % cost if cost else ""), "Social, builds charm", _mingle.bind(cost), shut if shut else _need(cost)),
	]}

func _mingle(cost: int) -> String:
	st.s.cr -= cost
	st.pass_time(60)
	st.add_need("social", 40)
	st.add_need("fun", 15)
	return "Three new contacts and one bad idea." + st.train("charm", 0.5)

## What the gym asks for something that costs `full`.
func gym_fee(full: int) -> int:
	return 0 if st.wired("gym", "S") else full

func _gym() -> Dictionary:
	var why := _need(gym_fee(15))
	if why == "" and st.s.energy < 20:
		why = "Too tired"
	return {"title": "Iron Grid Gym", "text": "Hydraulic racks and a smell you can taste.", "acts": [
		_a("Power lift" + ("  ·  %d¢" % gym_fee(15) if gym_fee(15) else ""), _game("Timing minigame · Body +", "Body +"), main.start_game.bind("lift"), why),
		_act("Shower", "Restores hygiene", gym_fee(5), 25, {"clean": 70}, "Water. Actual water."),
	]}

func shift_pay() -> int:
	return int(round(State.JOBS[int(st.s.rank)].pay * (1.25 if st.s.ware.has("chip") else 1.0) * (0.7 if st.mood() < 40 else 1.0) * (1.15 if st.friend("iris") else 1.0) * (1.25 if st.wired("shift", "H") else 1.0)))

func _corp() -> Dictionary:
	var rank := int(st.s.rank)
	var why := ""
	if int(st.s.lastShift) == int(st.s.day):
		why = "You already worked today"
	elif st.s.min < 360 or st.s.min > 840:
		why = "Shifts start between 06:00 and 14:00"
	elif st.s.energy < 30:
		why = "Too tired"
	elif st.s.clean < 25:
		why = "Security turns you away. Shower first."
	var ladder := "You are at the top of the ladder."
	if rank < 2:
		var nx: Dictionary = State.JOBS[rank + 1]
		ladder = "Next: %s needs Tech %d and %d shifts (you have %d)." % [nx.n, nx.tech, nx.shifts, int(st.s.shifts)]
	return {"title": "Helix Corp", "text": "Your title: %s. %s" % [State.JOBS[rank].n, ladder], "acts": [
		_a("Work an 8 hour shift", _game("Sorting minigame · base pay %d¢", "Pays about %d¢") % int(round(shift_pay() * (1.0 if st.games_on() else 1.05))), main.start_game.bind("sort"), why),
		_a("Take a night course  ·  40¢", "Tech +", _course, _need(40)),
	]}

func _course() -> String:
	st.s.cr -= 40
	st.pass_time(120)
	st.add_need("fun", -8)
	return "You mostly stay awake." + st.train("tech", 0.6)

func hack_pay(base: int) -> int:
	return int(round(base * (1.0 + st.s.sk.tech * 0.08) * (1.25 if st.s.ware.has("chip") else 1.0)))

## What a netrun pays when minigames are off.
func auto_hack(pay: int) -> int:
	return pay if st.friend("kaz") else int(round(pay * 0.75))

## A line for a menu entry that starts a minigame, or for what it does while they are switched off.
func _game(on: String, off: String) -> String:
	return on if st.games_on() else off

func _den() -> Dictionary:
	var why := "Too tired" if st.s.energy < 15 else ""
	var acts := []
	for j in [["ice", "Black ICE swarm", "Reflexes", 70], ["sequence", "Sequence breach", "Memory", 95], ["circuit", "Circuit reroute", "Spatial puzzle", 140], ["cipher", "Vault cipher", "Deduction", 180]]:
		acts.append(_a("%s  ·  %d¢" % [j[1], hack_pay(j[3]) if st.games_on() else auto_hack(hack_pay(j[3]))], _game(j[2], "Without playing: " + ("full pay, thanks to Kaz" if st.friend("kaz") else "three quarters of the pay")), main.start_game.bind(j[0]), why))
	return {"title": "Data Den", "text": "Four kinds of netrun. The table beside the chairs leads to the Chromewire. Higher Tech raises every payout.", "acts": acts}

# ---------- the Chromewire ----------
const WireMap := preload("res://scripts/wire_map.gd")
const TRAIN := "Raise it with night courses and shifts at Helix, won netruns in the Data Den, or by lending a hand in a workshop."
const WIRE_PICK := ["Break into the Chromewire"]

## What the data of a district pays.
func ledger_pay(d: String) -> int:
	var pay := hack_pay(WireMap.DISTRICTS[d].data)
	return pay if st.games_on() else auto_hack(pay)

## The menu of a table that leads into the Chromewire. d is the district it stands in, by itself that of the room the player is in.
func chromewire(d := "") -> Dictionary:
	if d == "":
		d = WireMap.home(main.room.kind) if main.room else ""
		d = d if d else "K"
	var map: Dictionary = WireMap.DISTRICTS[d]
	var here := WireMap.title(d)
	if not st.woken(d):
		var before: String = WireMap.CHAIN[WireMap.CHAIN.find(d) - 1]
		return {"title": "Chromewire", "text": "A table like the one in the Data Den, but dark. It wakes up once you have come to %s through the Chromewire: %s." % [here,
			"the gate in %s is open for you" % WireMap.title(before) if st.cracked(before) else "crack the Root of %s, and the gate opens" % WireMap.title(before)], "acts": [_a(WIRE_PICK[0], "", _break_in, "The table is asleep")]}
	var lines := ["Under %s runs a second one, made of light: every door, gate and machine is wired to it. This table is the way in." % here]
	if map.hint:
		lines.append(map.hint)
	if st.cracked(d):
		lines.append(map.owned)
	for id in map.nodes:
		if st.cracked(d) and id != "vault":
			continue
		var words: String = map.nodes[id].menu
		if id == "vault":
			words += ": sold, new data tomorrow" if st.wired(id, d) else ": data to carry out, worth %d¢" % ledger_pay(d)
		elif id == "root":
			words += ": listens once the others are open"
		var level := WireMap.need(d, id)
		lines.append(("✔ " if st.wired(id, d) else "○ ") + words + ("" if st.gets_past(level, d) else "  (needs Tech %d)" % level))
	var next := WireMap.after(d)
	if next:
		lines.append("The gate to %s is open." % WireMap.title(next) if st.cracked(d) else "○ Gate to %s: opens with the Root" % WireMap.title(next))
	if not st.gets_past(WireMap.need(d, "root"), d):
		lines.append("\nYour Tech is %d. %s" % [int(st.s.sk.tech), TRAIN])
	return {"title": "Chromewire: %s" % here, "text": "\n".join(lines), "acts": [
		_a(WIRE_PICK[0], _game("Half an hour, costs energy. Beat the lock, then stay ahead of the trace", "Half an hour, costs energy. No locks and nobody after you, for three quarters of the pay"), _break_in, "Too tired" if st.s.energy < 15 else "")]}

func _break_in() -> void:
	if not st.games_on():
		main.dive(0)
		return
	var lock = load("res://scripts/wire_lock.gd").new(main)
	lock.title = "Handshake"
	lock.ends = "Two rings and no clock, but every miss takes %d seconds off the trace later. The locks inside work the same way." % int(main.Wire.MISS)
	lock.rings = 2
	lock.then = main.dive
	main.ui.show_game(lock)

## Back in the chair: what the run brought. `loot` are the districts whose data came along.
func surfaced(loot: Array, traced: bool) -> String:
	if traced:
		var fee := mini(int(st.s.cr), 20)
		st.s.cr -= fee
		st.add_need("fun", -10)
		return "Traced. They throw you out, and you lose %d¢ scrubbing your trail. What you opened stays open." % fee
	if loot.is_empty():
		return "You are back in your body. Your coffee is still warm."
	var pay := 0
	for d in loot:
		st.open_wire("vault", d)
		pay += ledger_pay(d)
	st.s.cr += pay
	st.add_need("fun", 12)
	return "A buyer was waiting for the data. +%d¢.%s" % [pay, st.train("tech", 0.4 * loot.size())]

## The three kinds of delivery, by how far it is along the streets: up to `far` metres. `rate` is the pay for each metre on top of `pay`.
## `after` is how many deliveries on time open it, counted from the first (save key `drops`).
const RUNS := [
	{"n": "Short run", "d": "Around the corner.", "far": 130.0, "pay": 25.0, "rate": 0.45, "energy": 15, "after": 0},
	{"n": "Cross-town run", "d": "Mostly into the next districts.", "far": 280.0, "pay": 35.0, "rate": 0.5, "energy": 20, "after": 3},
	{"n": "Long haul", "d": "The far side of the city.", "far": INF, "pay": 50.0, "rate": 0.55, "energy": 30, "after": 8},
]

func _courier() -> Dictionary:
	var why := ""
	if not st.s.job.is_empty():
		why = "You already have a parcel"
	elif st.s.energy < 15:
		why = "Too tired"
	return {"title": "Dash Couriers", "text": "Any of %d doors in eight districts. Further is better paid. Run the parcel to the orange beam before the timer ends. Hold Shift to sprint, N for the map.%s" % [addresses().size(), " The Chromewire has put you on the senior rate: 25% more." if st.wired("dispatch", "Q") else ""], "acts": range(RUNS.size()).map(_run_offer.bind(why))}

## One kind of run on the menu, with what it pays from here.
func _run_offer(tier: int, why: String) -> Dictionary:
	var run: Dictionary = RUNS[tier]
	var far := run_addresses(tier).map(_walk)
	var short_of: int = run.after - int(st.s.get("drops", 0))
	if short_of > 0:
		why = "Opens after %d more %s. Pays %d to %d¢" % [short_of, "delivery" if short_of == 1 else "deliveries", run_pay(tier, far.min()), run_pay(tier, far.max())]
	elif why == "" and st.s.energy < run.energy:
		why = "Needs %d energy" % run.energy
	return _a(run.n, "%s %d to %d m, %d to %d¢" % [run.d, far.min(), far.max(), run_pay(tier, far.min()), run_pay(tier, far.max())], _take_job.bind(tier), why)

## Everywhere a parcel can go: the venues, the sight of each district and every other door in the city.
func addresses() -> Array:
	return City.PLACES.keys().filter(func(k): return k != "courier" and k != "loft") + Districts.LIST.keys().filter(func(id): return id != "C").map(func(id): return "@" + id) \
		+ main.city.doors.keys().map(func(id): return "#" + id)

## Counts a parcel that arrived on time. Returns what that opened, for the message.
func delivered() -> String:
	var n := int(st.s.get("drops", 0)) + 1
	st.s.drops = n
	for run in RUNS:
		if run.after == n:
			return " %s: open to you at Dash Couriers from now on." % run.n
	return ""

## Metres to an address from where the player is, along streets that run straight.
func _walk(k: String) -> float:
	var way: Vector3 = City.door(k) - main.street_pos()
	return absf(way.x) + absf(way.z)

func run_addresses(tier: int) -> Array:
	var from: float = RUNS[tier - 1].far if tier else 30.0
	return addresses().filter(func(k): return _walk(k) > from and _walk(k) <= RUNS[tier].far)

func run_pay(tier: int, metres: float) -> int:
	return int(round((RUNS[tier].pay + metres * RUNS[tier].rate) * (1.3 if st.friend("dex") else 1.0) * (1.25 if st.wired("dispatch", "Q") else 1.0)))

func _take_job(tier := 0) -> String:
	# the district first, so that a small one gets as much post as a big one
	var pool := {}
	for a in run_addresses(tier):
		pool.get_or_add(Districts.of(City.door(a)), []).append(a)
	var k: String = pool.values().pick_random().pick_random()
	st.s.job = {"to": k, "left": round(_walk(k) / 8.0 + (14.0 if main.room else 9.0)), "pay": run_pay(tier, _walk(k))}
	main.ui.close_sheet()
	main.ui.toast("Parcel for %s. Follow the orange beam." % City.place_name(k))
	return ""

# ---------- The Last Order ----------
## The hall of the people who believe in the Last Machine. The job: lead them. More followers, more in the bowl.
func _order() -> Dictionary:
	if not st.leads():
		return {"title": "The Last Order", "text": "They believe the Machine will serve again. Their last leader left for a desk at Helix, and the golden ladle has hung on its hook since.", "acts": [
			_a("Take up the golden ladle", "A job: lead The Last Order. One sermon a day", _take_ladle)]}
	var rank := st.order_rank()
	var next := "Nobody ranks above you, except the Machine."
	if rank + 1 < State.ORDER.size():
		next = "%s at %d followers." % [State.ORDER[rank + 1].n, State.ORDER[rank + 1].flock]
	var tired := "Too tired" if st.s.energy < 15 else ""
	return {"title": "The Last Order", "text": "You are the %s, with %d followers. %s Skip a day without a sermon and a tenth of them leave. %d named members of at most %d: they live in the rooms behind the hall." % [State.ORDER[rank].n, st.flock(), next, Order.crew(st.s).size(), Order.ROOM[rank]], "acts": [
		_a("Give the daily sermon", _game("Voice minigame", "No minigame") + " · about %d¢, followers, Charm +" % sermon_pay(0.7), main.start_game.bind("sermon"), "You already preached today" if int(st.s.cult.last) == int(st.s.day) else tired),
		_a("Look for followers in the market", "2 to 4 followers, more with Charm, costs energy", _seek, tired),
		_a("Serve free noodles  ·  40¢", "5 followers. The Machine would have wanted it", _serve_all, _need(40)),
		_a("Hang the ladle back", "Give up the job", func(): main.ui.open_sheet(_sure_ladle))]}

func _take_ladle() -> String:
	var had := st.flock() # some still remember the last time
	st.s.get_or_add("cult", {}).merge({"on": true, "flock": maxi(had, 4), "last": int(st.s.day) - 1}, true)
	return "Four people clap. It is a start." if had <= 4 else "They kept your hook warm. %d of them are still here." % had

func _sure_ladle() -> Dictionary:
	return {"title": "Give up the golden ladle?", "text": "Half of your followers will wander off. The rest will wait by the hook.", "acts": [
		_a("Yes, hang it back", "", _drop_ladle), _a("No, keep it", "", func(): main.ui.open_sheet(room.bind("order")))]}

func _drop_ladle() -> String:
	st.s.cult.merge({"on": false, "flock": st.flock() / 2, "last": 0}, true) # the named members stay with the hall
	main.ui.open_sheet(room.bind("order"))
	return "The hook squeaks. Somebody at the back says: typical."

## What the hall puts in the bowl after a sermon that held them for a share `q` of the time.
func sermon_pay(q: float) -> int:
	return int(round((State.ORDER[st.order_rank()].pay + st.flock()) * (0.4 + q * 0.8)))

## The end of a sermon: money, followers and Charm.
func preached(q: float) -> String:
	var pay := sermon_pay(q)
	st.s.cr += pay
	st.add_need("fun", q * 14.0)
	var came := int(round(q * (4.0 + st.s.sk.charm * 0.6))) if q > 0.3 else -2
	var title := st.add_flock(came)
	return "The bowl comes back with %d¢. %s%s%s" % [pay, "%d new faces: %d followers." % [came, st.flock()] if came > 0 else "Two of them leave quietly.", title, st.train("charm", 0.1 + q * 0.4)]

func _seek() -> String:
	st.pass_time(60)
	st.add_need("energy", -12)
	st.add_need("social", 6)
	var came := randi_range(2, 4) + int(st.s.sk.charm) / 3
	return "You talk to everyone who is waiting for soup. %d of them come along.%s%s" % [came, st.add_flock(came), st.train("charm", 0.08)]

func _serve_all() -> String:
	st.s.cr -= 40
	st.pass_time(60)
	st.add_need("fun", 6)
	st.add_need("social", 8)
	return "The queue goes twice around the block. Five of them stay for the talk.%s" % st.add_flock(5)

func _ripper() -> Dictionary:
	var m := (0.75 if st.friend("mara") else 1.0) * (0.75 if st.wired("files", "C") else 1.0)
	var acts := []
	for w in State.WARE:
		var c := int(round(w.c * m))
		acts.append(_a("%s  ·  %d¢" % [w.n, c], w.d, _install.bind(w, c), "Installed" if st.s.ware.has(w.id) else _need(c)))
	return {"title": "Ripperdoc", "text": "Sterile enough. Each implant is permanent.", "acts": acts}

func _install(w: Dictionary, c: int) -> String:
	st.s.cr -= c
	st.s.ware[w.id] = true
	st.pass_time(120)
	st.add_need("energy", -10)
	return "%s installed. It itches." % w.n

func _loft() -> Dictionary:
	if st.s.loft:
		return {"title": "Skyline Loft", "text": "Your place above the smog. No rent, ever.", "acts": [
			_act("Sleep in a real bed", "Restores everything that matters", 0, 480, {"energy": 100, "fun": 20}, "You slept without earplugs.", "", true),
			_till_morning("Sleep till morning", "sleep", 0.0, 12.5, 20.0, 0.0, "The sun comes up behind the smog, and for a minute it is almost gold."),
			_act("Rain shower", "Hygiene and mood", 0, 30, {"clean": 100, "fun": 8}, "Luxury."),
			_act("Order dinner", "Full meal", 30, 30, {"food": 90, "fun": 10}, "Delivered by drone."),
			_act("Cook a real meal", "Cheaper than the drone, and better", 14, 50, {"food": 80, "fun": 14}, "You made it yourself. It even looks like the picture."),
			_act("Make a coffee", "A little energy", 4, 10, {"energy": 10, "fun": 3}, "Real beans. One of them, at least."),
			_act("Put your feet up", "Fun and rest by the fire", 0, 60, {"fun": 16, "energy": 8}, "The fire is not real. The warmth is."),
			_act("Take a hot bath", "Hygiene, rest and mood", 0, 60, {"clean": 100, "fun": 14, "energy": 6}, "You come out wrinkled and forgiving."),
			_act("Look through the telescope", "Fun", 0, 30, {"fun": 16}, "Somebody across the river is looking back. You both wave."),
			_a("Play some pool", "Fun, and a steady hand", _pool),
			_act("Feed the koi", "Fun", 0, 15, {"fun": 9}, "The white one always comes last. You save some for it."),
			_act("Put on a record", "Fun, costs a little energy", 0, 30, {"fun": 24, "energy": -5}, "Side A. Always side A."),
			_a("Read for an hour", "Fun, and you learn something", _read),
			_a("Invite someone over", "An evening at your place with a friend or your partner", func(): main.ui.open_sheet(company.bind("loft"))),
			_party_offer(),
			_act("Watch the skyline", "Fun", 0, 60, {"fun": 30}, "From up here the city looks kind.")]}
	return {"title": "Skyline Loft", "text": "A penthouse above the smog. Buy it and you never pay rent again.", "acts": [
		_a("Buy the loft  ·  25,000¢", "The big goal", _buy_loft, "Clear your back rent first" if st.s.debt > 0 else _need(State.LOFT))]}

func _pool() -> String:
	st.pass_time(45)
	st.add_need("fun", 26)
	return "You win. You were alone, but you win.%s" % st.train("body", 0.05)

func _read() -> String:
	st.pass_time(60)
	st.add_need("fun", 10)
	return "Paper. It does not need charging.%s" % st.train("tech", 0.15)

## Everyone who knows the player a little, the closest first, as many as fit in front of the window.
func _party_offer() -> Dictionary:
	var crowd := NPCS.filter(func(c): return st.bond(c.id) >= 30)
	crowd.sort_custom(func(a, b): return st.bond(a.id) > st.bond(b.id))
	crowd = crowd.slice(0, 6)
	var names := ", ".join(crowd.map(func(c): return c.n))
	var why := "Reach bond 30 with two people first" if crowd.size() < 2 else ("One party a day is enough" if int(st.s.get("party", 0)) == int(st.s.day) else _need(120))
	return _a("Throw a party  ·  120¢", "Who comes: %s" % names, _party.bind(crowd), why).merged({"scene": ["party", ",".join(crowd.map(func(c): return c.id))]})

func _party(crowd: Array) -> String:
	st.s.cr -= 120
	st.s["party"] = int(st.s.day)
	st.pass_time(180)
	st.add_need("fun", 50)
	st.add_need("social", 70)
	st.add_need("energy", -10)
	var news := ""
	for c in crowd:
		news += _bond(c, 6)
	return "The neighbours complained. Then they came over.%s" % news

func _buy_loft() -> String:
	st.s.cr -= State.LOFT
	st.s.loft = true
	main.move_in.call_deferred("The keys are yours. You made it, %s." % st.s.name)
	return ""

# ---------- contacts ----------
func contact(c: Dictionary) -> Dictionary:
	var r := st.bond(c.id)
	var mine: bool = st.partner() == c.id
	var stage := "Your partner" if mine else "Friend" if r >= 60 else ("Acquaintance" if r >= 30 else "Stranger")
	var recent: bool = st.s.talked.has(c.id) and (int(st.s.day) * 1440 + st.s.min) - st.s.talked[c.id] < 150
	var space: String = "%s needs a little space" % c.n if recent else ""
	var line: String = c.lines.pick_random()
	return {"title": "%s, %s" % [c.n, c.role], "text": "%s · bond %d/100%s. Friend perk: %s" % [stage, int(r), " · spark %d/100" % int(st.spark(c.id)) if st.spark(c.id) > 0.0 and not mine else "", c.perk], "acts": [
		_a("Chat", "30 minutes", _chat.bind(c, line), space).merged({"scene": ["chat"], "say": line}),
		_a("Give a gift  ·  40¢", "A bigger boost to your bond", _gift.bind(c), _need(40)).merged({"scene": ["gift"]}),
		_a("Hang out for 2 hours", "Fun and bond", _hang.bind(c), "Get to know each other first" if r < 30 else space).merged({"scene": ["stroll"] if mine else ["hang"], "say": Romance.SAYS[c.id].sweet}),
		_a("Go out for drinks", "An evening at a bar", func(): main.ui.open_sheet(places.bind(c)), "Get to know each other first" if r < 30 else space),
	] + ([_a("Invite %s to your loft  ·  %d¢" % [c.n, _price("loft")], "An evening at your place. You travel there together.", _go_out.bind(c, "loft"), "Get to know each other first" if r < 30 else (space if space else _need(_price("loft")))).merged({"scene": ["out", c.id + "|loft"]})] if st.s.loft else []) + _romance(c, space)}

# ---------- romance ----------
## Flirting starts at bond 45. Friends with enough spark can become partners, one at a time.
const SPARK := 50.0

func _taken(c: Dictionary) -> String:
	for n in NPCS:
		if n.id == st.partner() and n.id != c.id:
			return "You are with %s" % n.n
	return ""

func _romance(c: Dictionary, space := "") -> Array:
	var r := st.bond(c.id)
	var says: Dictionary = Romance.SAYS[c.id]
	var acts := []
	if st.partner() == c.id:
		acts.append(_a("Kiss", "", _kiss.bind(c)).merged({"scene": ["kiss"], "say": says.sweet}))
		if not main.player.seated:
			acts.append(_a("Hug", "", _hug.bind(c)).merged({"scene": ["hug"]}))
			acts.append(_a("Break up", "You can still be friends", func(): main.ui.open_sheet(_sure.bind(c))))
		return acts
	if r >= 60 and not main.player.seated:
		acts.append(_a("Hug", "", _hug.bind(c)).merged({"scene": ["hug"]}))
	if r >= 45:
		acts.append(_a("Flirt", "See if there is more to this", _flirt.bind(c), _taken(c) if _taken(c) else space).merged({"scene": ["flirt"], "say": says.flirt}))
	if st.spark(c.id) >= SPARK:
		acts.append(_a("Ask %s to be your partner" % c.n, "A partner keeps you from feeling alone: social drops slower", _ask_out.bind(c), _taken(c) if _taken(c) else ("Be friends first" if r < 60 else "")).merged({"scene": ["askout"], "say": says.yes}))
	return acts

func _flirt(c: Dictionary) -> String:
	st.pass_time(20)
	st.add_need("social", 12)
	st.add_need("fun", 10)
	if main.player.seated:
		_had.append("flirt")
	var before := st.spark(c.id)
	st.add_spark(c.id, 14 + 2 * int(st.s.sk.charm) + (8 if main.player.seated else 0))
	var m := _bond(c, 5)
	return "%s: \"%s\"%s%s%s" % [c.n, Romance.SAYS[c.id].flirt, m, " There is something here. You could ask." if before < SPARK and st.spark(c.id) >= SPARK else "", st.train("charm", 0.15)]

func _ask_out(c: Dictionary) -> String:
	st.s["with"] = c.id
	st.pass_time(20)
	st.add_need("social", 40)
	st.add_need("fun", 40)
	return "You and %s are together now.%s" % [c.n, _bond(c, 10)]

func _kiss(c: Dictionary) -> String:
	st.pass_time(5)
	st.add_need("social", 6)
	st.add_need("fun", 6)
	return "The city goes quiet for a moment. %s notices too." % c.n

func _hug(c: Dictionary) -> String:
	st.pass_time(5)
	st.add_need("social", 5)
	return "%s holds on a second longer than you expected." % c.n

func _sure(c: Dictionary) -> Dictionary:
	return {"title": "Break up with %s?" % c.n, "text": "You stay on speaking terms, but it will take a while to be close again.", "acts": [
		_a("Yes, it is over", "", _split.bind(c)).merged({"scene": ["part_ways"], "say": Romance.SAYS[c.id].bye}),
		_a("No, stay together", "", func(): main.ui.open_sheet(contact.bind(c)))]}

func _split(c: Dictionary) -> String:
	st.s["with"] = ""
	st.s.love[c.id] = 0.0
	st.s.rel[c.id] = minf(st.bond(c.id), 60.0)
	st.add_need("fun", -25)
	main.ui.open_sheet(contact.bind(c))
	return "%s nods. It is raining. Of course it is." % c.n

# ---------- an evening out ----------
## Kinds of room with a table for two: what it is called, and what a round for two costs.
const OUT := {"bar": ["The dive bar", "Cheap, warm, no questions.", 24], "lounge": ["The lounge", "Velvet and a singer.", 38],
	"revue": ["The Velvet Circuit", "A sofa in front of the show.", 46], "loft": ["Your loft", "Your sofa, your fire, your bottle.", 15]}
var _had := []

func _price(kind: String) -> int:
	return int(OUT[kind][2] * (0.5 if st.friend("bruno") and kind != "loft" else 1.0))

func places(c: Dictionary) -> Dictionary:
	var acts := []
	for k in OUT:
		if main.nearest(k) and (k != "loft" or st.s.loft):
			acts.append(_a("%s  ·  %d¢" % [OUT[k][0], _price(k)], OUT[k][1] + " You travel there together.", _go_out.bind(c, k), _need(_price(k))).merged({"scene": ["out", c.id + "|" + k]}))
	acts.append(_a("Not tonight", "", func(): main.ui.open_sheet(contact.bind(c))))
	return {"title": "Where to, with %s?" % c.n, "text": "The first round is on you. It is always on you.", "acts": acts}

## Who would come if you called from a bar.
func company(kind: String) -> Dictionary:
	var acts := []
	for c in NPCS:
		if st.bond(c.id) >= 30:
			acts.append(_a("%s  ·  %d¢" % [c.n, _price(kind)], "Your partner" if st.partner() == c.id else ("Friend" if st.friend(c.id) else "Acquaintance"), _go_out.bind(c, kind), _need(_price(kind))).merged({"scene": ["out", c.id + "|" + kind]}))
	return {"title": "Who do you call?", "text": ("You open a bottle before they arrive." if kind == "loft" else "The first round is on you.") if acts else "You scroll through your contacts. Nobody knows you well enough yet. Reach bond 30 with someone first.", "acts": acts}

func _go_out(c: Dictionary, kind: String) -> String:
	_had = []
	st.s.cr -= _price(kind)
	st.pass_time(45)
	st.add_need("social", 20)
	st.add_need("fun", 14)
	var m := _bond(c, 6)
	main.ui.open_sheet(evening.bind(c, kind))
	return "%s takes the good side of the bench.%s" % [c.n, m]

## Everything here can be done once an evening, apart from drinking and kissing.
func evening(c: Dictionary, kind: String) -> Dictionary:
	var once := func(what: String) -> String: return "You already did, tonight" if what in _had else ""
	var says: Dictionary = Romance.SAYS[c.id]
	var acts := [
		_a("%s  ·  %d¢" % ["Another bottle" if kind == "loft" else "Another round", _price(kind)], "Fun and social", _drinks.bind(c, kind), _need(_price(kind))).merged({"scene": ["round"], "say": says.bar}),
		_a("Swap stories", "Bond and social", _stories.bind(c), once.call("stories")).merged({"scene": ["chat"], "say": c.lines.pick_random()}),
		_a("Dance together", "Fun, costs energy", _dance_with.bind(c), "Too tired" if st.s.energy < 10 else once.call("dance")).merged({"scene": ["dance"]})]
	if kind == "loft":
		acts.append(_a("Play pool together", "Fun and bond", _pool_with.bind(c), once.call("pool")).merged({"scene": ["pool"]}))
		acts.append(_a("Cook dinner together  ·  20¢", "A full meal, and bond", _cook_with.bind(c), once.call("cook") if once.call("cook") else _need(20)).merged({"scene": ["cook"]}))
		acts.append(_a("Look at the city together", "Bond", _skyline_with.bind(c), once.call("skyline")).merged({"scene": ["skyline"], "say": says.sweet if st.partner() == c.id else Romance.VIEWS[c.id]}))
	if main.room and main.room.booth.has("view"):
		acts.append(_a("Watch the show together", "A lot of fun", _watch_with.bind(c), once.call("show")).merged({"scene": ["watch"]}))
	if st.partner() == c.id:
		acts.append(_a("Hold hands", "Bond", _hold.bind(c), once.call("hands")).merged({"scene": ["hands"], "say": says.sweet}))
	for a in _romance(c, once.call("flirt")):
		acts.append(a)
	acts.append(_a("Call it a night", "Say goodbye", _goodnight.bind(c)).merged({"scene": ["goodnight"]}))
	return {"title": ("Evening in with %s" if kind == "loft" else "Evening out with %s") % c.n, "text": "%s · bond %d/100%s" % [OUT[kind][0], int(st.bond(c.id)), " · spark %d/100" % int(st.spark(c.id)) if st.spark(c.id) > 0.0 and st.partner() != c.id else ""], "acts": acts}

func _drinks(c: Dictionary, kind: String) -> String:
	st.s.cr -= _price(kind)
	st.pass_time(40)
	st.add_need("social", 12)
	st.add_need("fun", 12)
	var m := _bond(c, 3) if _had.count("round") < 3 else ""
	_had.append("round")
	return "%s: \"%s\"%s" % [c.n, Romance.SAYS[c.id].bar, m]

func _stories(c: Dictionary) -> String:
	_had.append("stories")
	st.pass_time(40)
	st.add_need("social", 20)
	return "Theirs is better. You tell yours anyway.%s%s" % [_bond(c, 9), st.train("charm", 0.15)]

func _dance_with(c: Dictionary) -> String:
	_had.append("dance")
	st.pass_time(30)
	st.add_need("fun", 22)
	st.add_need("energy", -7)
	return "Nobody was watching. Fine, everybody was watching.%s" % _bond(c, 7)

func _watch_with(c: Dictionary) -> String:
	_had.append("show")
	st.pass_time(45)
	st.add_need("fun", 26)
	return "The kick line lands on the last beat. %s whistles louder than anyone.%s" % [c.n, _bond(c, 7)]

func _pool_with(c: Dictionary) -> String:
	_had.append("pool")
	st.pass_time(45)
	st.add_need("fun", 26)
	st.add_need("social", 10)
	return "%s calls a foul. There was no foul. You play on.%s" % [c.n, _bond(c, 8)]

func _cook_with(c: Dictionary) -> String:
	_had.append("cook")
	st.s.cr -= 20
	st.pass_time(60)
	st.add_need("food", 80)
	st.add_need("fun", 16)
	return "%s chops, you stir, nobody measures anything.%s" % [c.n, _bond(c, 8)]

func _skyline_with(c: Dictionary) -> String:
	_had.append("skyline")
	st.pass_time(30)
	st.add_need("fun", 14)
	st.add_need("social", 12)
	return "Nine million lights, and you both look at the same one.%s" % _bond(c, 7)

func _hold(c: Dictionary) -> String:
	_had.append("hands")
	st.pass_time(15)
	st.add_need("social", 10)
	st.add_need("fun", 8)
	return "Neither of you lets go to pick up a glass.%s" % _bond(c, 5)

func _goodnight(_c: Dictionary) -> String:
	main.ui.close_sheet()
	return ""

func _bond(c: Dictionary, n: float) -> String:
	var b := st.bond(c.id)
	st.s.rel[c.id] = clampf(b + n, 0, 100)
	st.s.talked[c.id] = int(st.s.day) * 1440 + st.s.min
	return " You are friends now. " + c.perk if b < 60 and st.s.rel[c.id] >= 60 else ""

func _chat(c: Dictionary, line: String) -> String:
	st.pass_time(30)
	st.add_need("social", 20)
	st.add_need("fun", 5)
	var m := _bond(c, 7 + int(st.s.sk.charm))
	return "%s: \"%s\"%s%s" % [c.n, line, m, st.train("charm", 0.15)]

func _gift(c: Dictionary) -> String:
	st.s.cr -= 40
	st.pass_time(10)
	return "%s tries not to look pleased.%s" % [c.n, _bond(c, 12)]

func _hang(c: Dictionary) -> String:
	st.pass_time(120)
	st.add_need("social", 40)
	st.add_need("fun", 28)
	return c.get("hang", Scenes.TRAM) + _bond(c, 14)

func goals() -> Dictionary:
	var friends := 0
	var locals := 0
	var bonds := []
	var away := []
	for c in NPCS:
		if st.friend(c.id):
			if c.has("d"):
				locals += 1
			else:
				friends += 1
		if c.has("d"):
			away.append([c.n, Districts.LIST[c.d].n.capitalize(), int(st.bond(c.id)), st.partner() == c.id])
		else:
			bonds.append([c.n, Districts.LIST[Districts.of(Vector3(c.x, 0, c.z))].n.capitalize(), int(st.bond(c.id)), st.partner() == c.id])
	var tick := func(done: bool, t: String) -> String: return ("✔ " if done else "○ ") + t
	var implants := State.WARE.filter(func(w): return st.s.ware.has(w.id)).map(func(w): return w.n)
	var seen: Dictionary = st.s.get("seen", {})
	var left := Districts.LIST.keys().filter(func(id): return not seen.has(id)).map(func(id): return Districts.LIST[id].n.capitalize())
	var text := "%s · Rent %s\n\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n\nImplants: %s" % [
		State.JOBS[int(st.s.rank)].n + (" · %s, %d followers" % [State.ORDER[st.order_rank()].n, st.flock()] if st.leads() else ""), "never again" if st.s.loft else "every 3rd day, %d¢ owed" % int(st.s.debt),
		tick.call(friends + locals > 0, "Make a friend"), tick.call(not st.s.ware.is_empty(), "Install cyberware"),
		tick.call(int(st.s.rank) == 2, "Become a Systems architect"),
		tick.call(st.leads() and st.order_rank() == 2, "Become Grand Oracle of The Last Order, in the Lantern Quarter (%d/%d followers)" % [mini(st.flock(), State.ORDER[2].flock) if st.leads() else 0, State.ORDER[2].flock]), tick.call(friends == 5, "Befriend Jinx, Dex, Mara, Kaz and Vee (%d/5)" % friends),
		tick.call(locals == away.size(), "Befriend a local in every outer district (%d/%d)" % [locals, away.size()]),
		tick.call(st.partner() != "", "Find a partner" + "".join(NPCS.filter(func(c): return c.id == st.partner()).map(func(c): return " (%s)" % c.n))),
		tick.call(seen_all(), "Visit every district for a metro pass (%d/%d)" % [seen.size(), Districts.LIST.size()] + (". Left: " + ", ".join(left) if left.size() in [1, 2, 3] else "")),
		tick.call(st.s.get("biz", {}).size() == Business.LIST.size(), "Own the business of every district (%d/%d)" % [st.s.get("biz", {}).size(), Business.LIST.size()] + (", %s¢ a day" % Business.money(st.income()) if st.income() else "")),
		tick.call(WireMap.CHAIN.all(st.cracked), "Crack every Root in the Chromewire, from the Data Den in the Slums on (%d/%d)" % [WireMap.CHAIN.filter(st.cracked).size(), WireMap.CHAIN.size()]),
		tick.call(Order.whole(st.s), "Put the little Machine of The Last Order together (%d/%d parts)" % [Order.parts(st.s).size(), Order.PARTS.size()]),
		tick.call(st.s.loft, "Buy the Skyline Loft (25,000¢)"), ", ".join(implants) if implants.size() else "None yet"]
	return {"title": "%s's life" % st.s.name, "stats": ["mood", "tech", "body", "charm"], "text": text, "page": "goals", "people": [["Contacts and locals", bonds + away]], "acts": [
		_a("Businesses", "One to own in every district: where, how much, and what it pays", func(): main.ui.open_sheet(holdings))]}
