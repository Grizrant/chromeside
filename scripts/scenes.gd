extends Node
## Short acted moments: between the player and someone else, or the player alone with a bed or a wardrobe.
## Nothing here changes the rules. The menu hides, the scene plays, and then the choice takes effect.

const M := preload("res://scripts/mesh_lib.gd")
const Person := preload("res://scripts/character.gd")
const State := preload("res://scripts/state.gd")
const Romance := preload("res://scripts/romance.gd")
const Vending := preload("res://scripts/vending.gd")
const Talk := preload("res://scripts/smalltalk.gd")
const Gifts := preload("res://scripts/gifts.gd")
const Dance := preload("res://scripts/dance.gd")
const Home := preload("res://scripts/homelife.gd")

## Which scene goes with a menu entry, by how its label starts, and what is handed over in it.
const FOR := {
	"Synth ramen": ["meal", "bowl"], "Deluxe bowl": ["meal", "bowl"], "Chat at the counter": ["chat"],
	"Hot snack": ["meal", "snack"], "Canned coffee": ["drink", "can"], "Browse and haggle": ["haggle"],
	"Stim patch": ["buy", "packet"], "Cleansing wipes": ["buy", "packet"], "Have a drink": ["drink", "glass"],
	"Sleep 8 hours": ["sleep", "480"], "Power nap": ["sleep", "120"], "Sleep in a real bed": ["sleep", "480"],
	"Sleep 3 hours": ["rent", "180"], "Sleep till morning": ["sleep", "480"], "Rent the room till morning": ["rent", "480"], "Share a pot of tea": ["tea", "cup"], "Sit in the clean air": ["ask"],
	"Lend a hand": ["work"], "Shift crates": ["crates"], "Eat a real tomato": ["meal", "tomato"],
	"Light incense": ["incense"], "Work the room": ["mingle"], "Take a night course": ["ask"],
	"Order a cocktail": ["drink", "glass"], "Rent a quiet room": ["rent", "180"], "Sing with strangers": ["mingle"], "Share a pot of soup": ["tea", "cup"],
	"Short run": ["buy", "parcel"], "Cross-town run": ["buy", "parcel"], "Long haul": ["buy", "parcel"], "Buy the loft": ["deal", "card"], "Buy the place": ["deal", "card"],
	"Say a few words on air": ["chat"], "Pull the lever": ["slot"], "Drink a glass of clean water": ["drink", "water"], "Take tea under the moon": ["tea", "cup"],
	"Dream for an hour": ["sleep", "60"], "Drink warm honey milk": ["drink", "cup"], "Watch a pour": ["behold"], "Eat a grilled skewer": ["meal", "snack"],
	 "Reflex legs": ["implant"],
	"Take up the golden ladle": ["ordain", "ladle"], "Give the daily sermon": ["sermon", "ladle"], "Look for followers": ["seek"], "Serve free noodles": ["feast", "bowl"],
	"Watch the show": ["show"], "Tip the dancers": ["tip", "card"],
	"Eat nutrient paste": ["paste"], "Order dinner": ["dinner"], "Play for a while": ["arcade"], "Wash your clothes": ["wash"],
	"Doze in the warm aisle": ["doze"], "Leave a wish": ["offer", "note"], "Light a candle": ["offer", "candle"],
	"Vapor shower": ["shower"], "Rain shower": ["shower"], "Shower": ["shower"],
	"Cook a real meal": ["cook"], "Make a coffee": ["brew"], "Put your feet up": ["lounge"], "Take a hot bath": ["bath"], "Look through the telescope": ["scope"],
	"Play some pool": ["pool"], "Feed the koi": ["koi"], "Put on a record": ["record"], "Read for an hour": ["read"],
	"Sit by the pools": ["behold"], "Breathe at the vents": ["breathe"], "Watch the skyline": ["behold"],
	"Soy crisps": ["vend", "crisps"], "Protein bar": ["vend", "bar"], "Steamed bun": ["vend", "bun"],
	"Filtered water": ["vend", "water"], "Cherry soda": ["vend", "soda"], "Iced coffee": ["vend", "coffee"], "Volt tonic": ["vend", "volt"],
	"Synth stomach": ["implant"], "Aux heart": ["implant"], "Neural co-processor": ["implant"],
}
## What strangers behind counters say.
const LINES := {
	"noodle": ["Worst rain is in the south. No contest.", "You should have seen this place before the flood."],
	"pawn": ["That arm? One owner. Careful one, mostly.", "Fine. Fine! You are robbing me."],
	"corp": ["Room four. Bring your own chair.", "The course is mostly slides."],
	"lobby": ["You may sit. For forty-five minutes.", "The next opening is in eleven weeks."],
	"flat": ["So the lift is broken again.", "And then the landlord said, what lift?"],
	"club": ["I know a guy who knows your guy!", "Love the jacket! Is it stolen?"],
	"ripper": ["Hold still. This bit tickles.", "Do not sneeze for an hour."],
	"workshop": ["Hold that. No, the other end.", "If it twitches, let go."],
	"warehouse": ["Lift with the legs!", "That one goes over there. Gently."],
	"karaoke": ["You take the high part. I am saving my voice.", "Louder! They can still hear the traffic."],
	"shack": ["Sit. There is always one more bowl.", "Roof leaks on the left. Sit on the right."],
	"lounge": ["She sings that one for the dockers.", "First one is weak. Second one is not."],
	"order": ["The queue outside is long. Bring them in.", "Every bowl is a promise, they say.", "It blinked last night. I swear it blinked."],
	"cloister": ["Mind the pot.", "Somebody has folded your napkin into a hat."],
	"bones": ["Money on the table, hands off the table.", "You were never here. Neither was I.", "Lucky night? They all say that."],
	"revue": ["Second show is the good one. So is the first.", "On the house? No. But I respect the attempt."],
	"radio": ["You are on in three. Two.", "Say hello. Do not mention the mayor.", "That was good. Say it again, slower."],
	"casino": ["The house wishes you luck. The house does not mean it.", "Somebody won here once. Lovely person."],
	"water": ["Smell it. Exactly. Nothing.", "People cried when we opened the tap."],
	"tea": ["Careful, it is hot. And patient.", "The moon? We never switch it off."],
	"dream": ["Think of somewhere quiet.", "You may talk in your sleep. They all do."],
	"hive": ["They know me. They do not like me.", "One spoon is a summer, my gran said."],
	"forge": ["Stand behind the line. That line.", "That was a dishwasher. Now it is a gate."],
	"lobster": ["That one is Gerald. Not for sale.", "Mind the claws. And the bill."],
	"bar": ["This one is on the menu for a reason.", "To the rain. May it stop."],
}
const TRAM := "You ride the night tram to the end of the line."
const ASKS := ["You ask how the night is going.", "You ask what is new on the block.", "You ask about the rain, again.", "You tell the one about the eel."]
const THANKS := {
	"jinx": "For me? Fine. Free egg. One.", "dex": "It is not ticking, is it? Nice.", "mara": "No blood on it. That is new.",
	"bruno": "Nobody tips the door. Thank you.", "nan": "You should have bought turnips. Come here.", "sora": "I will share it with the Machine.",
	"iris": "I have to declare this. I will not.", "linden": "Is it seeds? It is seeds!", "ada": "It has bolts. You know me.", "tomas": "Dry! Do you know how rare that is?",
	"kaz": "Unencrypted? How trusting.", "vee": "I am putting this in a song.",
}

signal _tick(dt: float)

var main
## True while a scene plays. The menu is hidden and the player cannot walk away.
var active := false
## True while a scene is being broken off because one of the two has to go.
var leaving := false
var other: Node3D
## The bed or wardrobe the player is busy with, as its room describes it (see interior.gd), or empty.
var stage := {}
## The contact's data, or empty for people in rooms.
var who := {}

var _skip := false
var _step := 0.0 # how long the last frame was
var _home: Home
var _spoken := {}
var _side := Vector3.ZERO
var _mix := 0.0
var _clock := 0.0
var _shot := [] # where the camera stands and looks, instead of beside two people

# ---------- meeting and parting ----------
## Steps up to someone and greets them, if they have not met in the last while.
func meet(person: Node3D, data := {}) -> void:
	if other and other != person:
		part(false)
	other = person
	who = data
	_begin()
	_approach(1.9)
	var last: float = _spoken.get(person, -1000.0)
	_spoken[person] = _clock
	if _clock - last > 45.0:
		await _until_there()
		if data and main.st.bond(data.id) >= 30:
			await _shake()
		else:
			other.act("Wave")
			await _for(0.35)
			main.player.act("Wave")
			await _for(1.1)
	else:
		await _until_there()
	_end()

## Ends the conversation, or whatever the player was doing alone. With `wave`, the other one says goodbye.
func part(wave := true) -> void:
	if active:
		leaving = true
		_skip = true
		for i in 50: # every wait returns at once now, so this runs the scene to its end
			if not active:
				break
			_tick.emit(0.05)
		leaving = false
	var sat: bool = stage.get("kind", "") == "booth"
	if sat:
		_get_up()
	elif stage.get("kind", "") == "table" and main.room:
		main.room.close_table(stage.table)
	stage = {}
	_shot = []
	_zoom = 1.0
	if other == null:
		return
	var them := other
	other = null
	who = {}
	if is_instance_valid(main.player):
		main.player.rest()
	if is_instance_valid(them):
		them.rest()
		if wave:
			them.act("Wave")
			get_tree().create_timer(1.5).timeout.connect(them.stop.bind("Wave"))
		if sat and main.room:
			main.room.send_off(them)

func skip() -> void:
	_skip = true

func update(dt: float) -> void:
	_clock += dt
	if is_instance_valid(_client) and _client.visible: # nobody else moves them
		_client.animate(dt, _client.walk_on(dt))
	_step = dt
	_tick.emit(dt)

## The scene for a menu entry, or an empty array when nobody is there to act it out with.
static func pick(label: String) -> Array:
	for k in FOR:
		if label.begins_with(k):
			return FOR[k]
	return []

func play(scene: Array, say := "") -> void:
	if (other == null and stage.is_empty()) or active:
		return
	_begin()
	var kind: String = scene[0]
	var thing: String = scene[1] if scene.size() > 1 else ""
	if say == "" and main.room:
		say = LINES.get(main.room.kind, [""]).pick_random()
	if has_method("_" + kind):
		await call("_" + kind, thing, say)
	else: # things to do in the loft
		if _home == null:
			_home = Home.new(self)
		await _home.call("_" + kind, thing, say)
	_end()

func _begin() -> void:
	active = true
	_skip = false
	if other:
		_begin_watching()
	main.ui.scene_mode(true)

func _end() -> void:
	active = false
	main.ui.say("", "")
	main.ui.scene_mode(false)
	for p in [main.player, other]:
		if not is_instance_valid(p):
			continue
		if _skip:
			p.hurry()
		p.rest()
	if stage.get("kind", "") == "solo":
		main.player.sleep(false)
		if _jumped:
			_mix = 0.0
			_last = []
	_jumped = false
	if not stage.has("cam"):
		_shot = []
		_zoom = 1.0
	if other:
		_begin_watching()

func _begin_watching() -> void:
	main.player.watch(other)
	other.watch(main.player)
	if main.player.seated:
		return
	main.player.face(other.global_position)
	other.face(main.player.global_position)

## Both step towards each other as far as counters and tables allow.
func _approach(gap: float) -> void:
	var me: Node3D = main.player
	var a: Vector3 = me.global_position
	var b: Vector3 = other.global_position
	var way := Vector3(b.x - a.x, 0, b.z - a.z)
	var far := way.length()
	if far < 0.01:
		return
	way /= far
	var mine := 0.0
	while far - mine > gap and not main.blocked_for(me, a + way * (mine + 0.1)):
		mine += 0.1
	var theirs := 0.0
	while far - mine - theirs > gap and not main.blocked_for(other, b - way * (theirs + 0.1)):
		theirs += 0.1
	# too close: the player steps back
	while far - mine < gap - 0.15 and not main.blocked_for(me, a + way * (mine - 0.1)):
		mine -= 0.1
	_send(me, a + way * mine)
	_send(other, b - way * theirs)
	me.face(b)
	other.face(a)

## A cut to the other person standing right by the player, for when furniture keeps them apart.
func _beside(gap: float) -> void:
	var me: Vector3 = main.player.global_position
	var way: Vector3 = other.global_position - me
	if Vector2(way.x, way.z).length() < gap + 0.3:
		return
	for i in 16: # the free side nearest to where they are now
		var a := atan2(way.x, way.z) + ceilf(i * 0.5) * (1.0 if i % 2 else -1.0) * PI / 8.0
		var spot := me + Vector3(sin(a), 0, cos(a)) * gap
		if main.blocked_for(other, spot):
			continue
		await _fade(1.0)
		if not is_instance_valid(other):
			return
		other.go(Vector3(spot.x, other.global_position.y, spot.z))
		other.hurry()
		other.face(me)
		main.player.face(spot)
		_side = Vector3.ZERO
		await _for(0.3)
		await _fade(0.0)
		return

func _send(p: Node3D, to: Vector3) -> void:
	if absf(to.x - p.global_position.x) + absf(to.z - p.global_position.z) > 0.08:
		p.go(to)

# ---------- timing ----------
func _for(seconds: float) -> void:
	while seconds > 0.0 and not _skip and (stage or is_instance_valid(other)):
		seconds -= await _tick

func _until_there() -> void:
	var left := 2.5
	while left > 0.0 and not _skip and not (main.player.arrived() and (other == null or other.arrived())):
		left -= await _tick

func _say(name_: String, text: String) -> void:
	main.ui.say(name_, text)

func _name() -> String:
	return who.get("n", "")

# ---------- things ----------
func _thing(kind: String) -> Node3D:
	if kind == "parcel":
		return Gifts.parcel()
	var n := Node3D.new()
	var white := M.pbr(Color("e8e4da"), 0.35, 0.0)
	match kind:
		"bowl", "box": # where the hand goes under it; the food in it is "Fill" and sinks
			if kind == "bowl":
				M.add(n, M.cylinder(0.2, 0.11, 0.15, 20), M.pbr(Color("b8322a"), 0.25, 0.0), Vector3(0, 0.075, 0))
			else:
				M.add(n, M.rounded_box(0.3, 0.17, 0.3, 0.03, 0.01), white, Vector3(0, 0.085, 0))
				M.add(n, M.rounded_box(0.305, 0.05, 0.305, 0.03, 0.01), M.neon(Color("ff3d8b"), 0.7), Vector3(0, 0.07, 0))
			var food := M.add(n, M.cylinder(0.175, 0.175, 0.02, 20) if kind == "bowl" else M.rounded_box(0.26, 0.02, 0.26, 0.02, 0.005), M.pbr(Color("d8a050"), 0.2, 0.0), Vector3(0, 0.145 if kind == "bowl" else 0.17, 0))
			food.name = "Fill"
			for k in 5:
				var noodle := M.add(food, M.torus(0.03 + k * 0.012, 0.042 + k * 0.012), M.pbr(Color("f0cf86"), 0.4, 0.0), Vector3(cos(k * 2.4) * 0.07, 0.012, sin(k * 2.4) * 0.07))
				noodle.rotation = Vector3(0.25 * sin(k), 0, 0.2 * cos(k))
			M.add(food, M.sphere(0.035), M.pbr(Color("f6f0e4"), 0.3, 0.0), Vector3(-0.09, 0.012, 0.05))
			_held(n, "bowl", 0.0, Vector3(0, 0.15, -0.19 if kind == "bowl" else -0.15))
		"sticks":
			for x in [-0.012, 0.012]:
				var stick := M.add(n, M.cylinder(0.009, 0.006, 0.46, 6), M.pbr(Color("7a4a2c"), 0.5, 0.0), Vector3(x, -0.13, 0))
				stick.rotation.z = -x * 2.5
			var bite := Node3D.new()
			bite.name = "Bite"
			bite.visible = false
			n.add_child(bite)
			for k in 4:
				M.add(bite, M.capsule(0.012, 0.13), M.pbr(Color("f0cf86"), 0.4, 0.0), Vector3(cos(k * 1.6) * 0.018, -0.35, sin(k * 1.6) * 0.018))
			_held(n, "pinch", 0.0, Vector3(0, -0.36, 0))
			n.set_meta("aim", [Vector3(0.62, -0.75, -0.2), Vector3(0.6, 0.1, -0.75)])
		"can":
			M.add(n, M.cylinder(0.055, 0.055, 0.2, 16), M.pbr(Color("2a9a90"), 0.25, 0.8), Vector3(0, 0.02, 0))
			M.add(n, M.cylinder(0.057, 0.057, 0.05, 16), M.pbr(Color("f0e6d0"), 0.4, 0.1), Vector3(0, 0.03, 0))
			_held(n, "cup", 0.05, Vector3(0, 0.12, -0.045))
		"soda", "coffee", "volt": # a slim can with a stripe and an open lid
			var c: Color = {"soda": Color("c8243c"), "coffee": Color("5a3a26"), "volt": Color("c8e020")}[kind]
			M.add(n, M.cylinder(0.052, 0.052, 0.2, 18), M.pbr(c, 0.25, 0.6), Vector3(0, 0.02, 0))
			M.add(n, M.cylinder(0.0535, 0.0535, 0.045, 18), M.neon(Color("f4ecdc") if kind != "volt" else Color("40f0a0"), 0.6), Vector3(0, 0.03, 0))
			M.add(n, M.cylinder(0.044, 0.05, 0.012, 18), M.pbr(Color("c4c8cc"), 0.25, 0.9), Vector3(0, 0.125, 0))
			_held(n, "cup", 0.048, Vector3(0, 0.13, -0.042))
		"water":
			M.add(n, M.cylinder(0.05, 0.05, 0.22, 16), _clear(), Vector3(0, 0.0, 0), false)
			M.add(n, M.cylinder(0.022, 0.05, 0.06, 16), _clear(), Vector3(0, 0.14, 0), false)
			M.add(n, M.cylinder(0.0515, 0.0515, 0.06, 16), M.pbr(Color("2a8ad0"), 0.5, 0.0), Vector3(0, 0.01, 0))
			_fill(n, 0.044, 0.044, 0.2, -0.105, M.pbr(Color("9ad4e8"), 0.05, 0.0))
			_held(n, "cup", 0.046, Vector3(0, 0.175, -0.01))
		"bar": # out of its wrapper, bitten off from the end
			for k in 3:
				M.add(n, M.rounded_box(0.075, 0.075, 0.045, 0.012, 0.008), M.pbr(Color("6a4024"), 0.6, 0.0), Vector3(0, -0.12 - k * 0.075, 0)).name = "Piece%d" % k
			M.add(n, M.rounded_box(0.085, 0.13, 0.055, 0.012, 0.008), M.pbr(Color("e0a020"), 0.3, 0.5), Vector3(0, -0.06, 0))
			_held(n, "pinch", 0.0, Vector3(0, -0.3, 0))
			n.set_meta("aim", [Vector3(0.35, 0.8, 0.45), Vector3(0.7, 0.1, -0.7)])
			n.set_meta("bites", [-0.075, -0.15, -0.225, -0.3])
		"bun":
			var whole := M.add(n, M.sphere(0.1), M.pbr(Color("f0e6d2"), 0.55, 0.0), Vector3.ZERO)
			whole.name = "Whole"
			M.add(whole, M.sphere(0.03), M.pbr(Color("d8402a"), 0.5, 0.0), Vector3(0, 0.082, 0))
			M.add(n, M.cylinder(0.07, 0.085, 0.05, 14), M.pbr(Color("d8c8a0"), 0.9, 0.0), Vector3(0, -0.075, 0))
			_held(n, "cup", 0.085, Vector3(0, 0.03, -0.09))
		"crisps": # an open bag
			var foil := M.pbr(Color("d8402a"), 0.28, 0.45)
			M.add(n, M.sphere(0.1), foil, Vector3(0, -0.02, 0)).scale = Vector3(1.0, 1.35, 0.52)
			M.add(n, M.rounded_box(0.185, 0.19, 0.05, 0.02, 0.015), foil, Vector3(0, -0.02, 0))
			M.add(n, M.sphere(0.055), M.pbr(Color("f6e4a8"), 0.5, 0.0), Vector3(0, -0.02, 0)).scale = Vector3(1.1, 1.0, 1.0)
			for y in [-0.145, 0.105]:
				M.add(n, M.rounded_box(0.19, 0.03, 0.02, 0.008, 0.005), M.pbr(Color("c8ccd0"), 0.25, 0.8), Vector3(0, y, 0))
			_held(n, "cup", 0.05, Vector3(0, 0.12, 0))
		"crisp":
			var chip := M.add(n, M.sphere(0.034), M.pbr(Color("e8b850"), 0.6, 0.0), Vector3(0, -0.01, 0.03))
			chip.scale = Vector3(1.0, 0.25, 1.0)
			_held(n, "pinch", 0.0, Vector3(0, -0.02, 0.05))
		"glass":
			M.add(n, M.cylinder(0.068, 0.052, 0.21, 16), _clear(), Vector3(0, 0.02, 0), false)
			_fill(n, 0.058, 0.046, 0.17, -0.075, M.neon(Color("ff8a3d"), 0.8))
			_held(n, "cup", 0.058, Vector3(0, 0.125, -0.06))
		"cup":
			M.add(n, M.cylinder(0.078, 0.055, 0.13, 16), white, Vector3(0, 0.0, 0))
			M.add(n, M.cylinder(0.07, 0.07, 0.006, 16), M.pbr(Color("7a4a1c"), 0.15, 0.0), Vector3(0, 0.063, 0))
			_held(n, "cup", 0.062, Vector3(0, 0.066, -0.075))
		"snack": # three pieces on a skewer, eaten from the end
			M.add(n, M.cylinder(0.008, 0.008, 0.46, 6), M.pbr(Color("c8a070"), 0.7, 0.0), Vector3(0, -0.13, 0))
			for k in 3:
				var piece := M.add(n, M.rounded_box(0.1, 0.085, 0.1, 0.03, 0.02), M.pbr(Color("b8682a") if k % 2 == 0 else Color("d89a48"), 0.45, 0.0), Vector3(0, -0.12 - k * 0.095, 0))
				piece.name = "Piece%d" % k
			_held(n, "pinch", 0.0, Vector3(0, -0.36, 0))
			n.set_meta("aim", [Vector3(0.35, 0.8, 0.45), Vector3(0.7, 0.1, -0.7)])
		"tomato":
			var whole := M.add(n, M.sphere(0.1), M.pbr(Color("d02a1c"), 0.2, 0.0), Vector3.ZERO)
			whole.name = "Whole"
			M.add(whole, M.cylinder(0.03, 0.008, 0.02, 6), M.pbr(Color("3a7a2a"), 0.6, 0.0), Vector3(0, 0.095, 0))
			_held(n, "cup", 0.085, Vector3(0, 0.03, -0.09))
		"tube":
			var skin := M.add(n, M.rounded_box(0.12, 0.24, 0.07, 0.03, 0.02), M.pbr(Color("c8ccd0"), 0.3, 0.6), Vector3(0, -0.01, 0))
			skin.name = "Skin"
			M.add(skin, M.rounded_box(0.125, 0.06, 0.075, 0.03, 0.01), M.neon(Color("30d8a0"), 0.8), Vector3(0, -0.02, 0))
			M.add(n, M.cylinder(0.022, 0.03, 0.06, 10), M.pbr(Color("30d8a0"), 0.4, 0.0), Vector3(0, 0.14, 0))
			_held(n, "cup", 0.045, Vector3(0, 0.17, 0))
		"candle":
			M.add(n, M.cylinder(0.05, 0.055, 0.16, 14), M.pbr(Color("efe2c4"), 0.6, 0.0), Vector3.ZERO)
			M.add(n, M.sphere(0.022), M.neon(Color("ffb050"), 6), Vector3(0, 0.12, 0))
			var flame := OmniLight3D.new()
			flame.light_color = Color("ffa850")
			flame.light_energy = 1.4
			flame.omni_range = 3.0
			flame.position.y = 0.3
			n.add_child(flame)
			_held(n, "cup", 0.05, Vector3.ZERO)
		"note":
			M.add(n, M.rounded_box(0.16, 0.2, 0.012, 0.01), M.neon(Color("ff6a9a"), 0.7), Vector3(0, 0.06, 0))
			_held(n, "pinch", 0.0, Vector3.ZERO)
		"packet":
			M.add(n, M.rounded_box(0.2, 0.26, 0.07, 0.02), white, Vector3(0, 0.07, 0))
			M.add(n, M.rounded_box(0.12, 0.04, 0.075, 0.01), M.neon(Color("30d8a0"), 1.0), Vector3(0, 0.1, 0))
		"card":
			M.add(n, M.rounded_box(0.2, 0.13, 0.02, 0.01), M.neon(Color("35f2e0"), 1.2), Vector3(0, 0.07, 0))
		"ladle": # held upright, like a sceptre
			var brass := M.pbr(Color("e0b050"), 0.2, 0.9)
			M.add(n, M.cylinder(0.02, 0.024, 0.85, 10), brass, Vector3(0, 0.2, 0))
			M.add(n, M.sphere(0.035), brass, Vector3(0, -0.23, 0))
			M.add(n, M.cylinder(0.15, 0.08, 0.13, 20), brass, Vector3(0, 0.66, 0.1))
			M.add(n, M.cylinder(0.125, 0.125, 0.01, 20), M.neon(Color("ff9a3a"), 1.6), Vector3(0, 0.725, 0.1))
		"dipper": # the same one, put to work: the bowl hangs down
			var brass := M.pbr(Color("e0b050"), 0.2, 0.9)
			M.add(n, M.cylinder(0.024, 0.02, 1.0, 10), brass, Vector3(0, -0.32, 0))
			M.add(n, M.sphere(0.035), brass, Vector3(0, 0.19, 0))
			M.add(n, M.cylinder(0.15, 0.08, 0.13, 20), brass, Vector3(0, -0.84, 0.1))
		"crate":
			M.add(n, M.rounded_box(0.8, 0.55, 0.6, 0.04), M.pbr(Color("5a6a50"), 0.6, 0.3), Vector3(0.28, 0.0, 0.05))
		"incense":
			M.add(n, M.cylinder(0.01, 0.01, 0.45, 6), M.pbr(Color("6a3a20"), 0.8, 0.0), Vector3(0, 0.2, 0))
			M.add(n, M.sphere(0.022), M.neon(Color("ff6a2a"), 5), Vector3(0, 0.43, 0))
	return n

## Tells the hands how to hold a thing: the grip, half its width, and the spot on it that goes to the lips.
static func _held(n: Node3D, grip: String, thick: float, edge: Vector3) -> void:
	n.set_meta("grip", grip)
	n.set_meta("thick", thick / 1.67) # hands are measured before people are scaled up
	n.set_meta("edge", edge)

static func _clear() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.85, 0.95, 1.0, 0.28)
	m.roughness = 0.05
	return m

## What is in a glass. It stands on its own floor, so that scaling it down empties the glass.
static func _fill(n: Node3D, top: float, bottom: float, high: float, floor_: float, mat: Material) -> void:
	var pivot := Node3D.new()
	pivot.name = "Fill"
	pivot.position.y = floor_
	n.add_child(pivot)
	M.add(pivot, M.cylinder(top, bottom, high, 16), mat, Vector3(0, high * 0.5, 0), false)

## Takes part of something away: `left` is the share that remains after this bite or sip.
func _use(item: Node3D, left: float) -> void:
	if item == null or not is_instance_valid(item):
		return
	var fill: Node3D = item.get_node_or_null("Fill")
	if fill and item.get_meta("grip") == "cup":
		fill.scale.y = maxf(0.02, left)
	elif fill:
		fill.position.y = lerpf(0.05, fill.position.y, 0.0) if left <= 0.0 else lerpf(0.05, 0.145, left)
		fill.scale = Vector3.ONE * lerpf(0.72, 1.0, left)
	for k in 3:
		var piece: Node3D = item.get_node_or_null("Piece%d" % k)
		if piece and k >= int(round(left * 3.0)):
			piece.visible = false
			item.set_meta("edge", Vector3(0, item.get_meta("bites")[k] if item.has_meta("bites") else -0.36 + 0.095 * (3 - k), 0))
	if item.has_node("Whole"):
		item.get_node("Whole").scale = Vector3.ONE * lerpf(0.45, 1.0, left)
	if item.has_node("Skin"):
		item.get_node("Skin").scale = Vector3(1.0, 1.0, lerpf(0.3, 1.0, left))

## In front of the chest, a little towards the other person.
func _front(p: Node3D, ahead := 0.85, up := 0.62) -> Vector3:
	return Vector3(-0.1, p.height() * up, ahead) + p.drop()

## Hands something from one to the other. Over a wide counter it slides the last bit.
func _pass(from: Node3D, to: Node3D, item: Node3D) -> void:
	if item.has_meta("half"):
		await _pass_box(from, to, item)
		return
	from.hold(item)
	from.reach(_front(from))
	await _for(0.45)
	to.reach(_front(to))
	await _for(0.4)
	if _skip or not is_instance_valid(other):
		from.hold(null)
		item.queue_free()
		return
	var a: Vector3 = item.global_position
	from.hold(null)
	main.add_child(item)
	var t := 0.0
	var long := clampf(a.distance_to(to.hand()) * 0.35, 0.08, 0.35)
	while t < 1.0 and not _skip:
		t += (await _tick) / long
		item.global_position = a.lerp(to.hand() + Vector3(0, 0.04, 0), smoothstep(0.0, 1.0, minf(t, 1.0)))
	to.hold(item)
	from.reach(null)
	await _for(0.25)

## In front of the belly, for a box in both hands.
func _lap(p: Node3D, ahead := 0.62, up := 0.56) -> Vector3:
	return Vector3(0, p.height() * up, ahead) + p.drop()

## Hands over a box: it is held out on both palms, taken by its sides, and both have it for a moment.
func _pass_box(from: Node3D, to: Node3D, item: Node3D) -> void:
	if item.get_parent() != from:
		from.carry(item, _lap(from))
		await _for(0.45)
	to.watch(item)
	from.carry(item, _lap(from, 0.84, 0.6))
	await _for(0.3)
	var t := 0.0
	while t < 0.5 and not _skip and is_instance_valid(to):
		to.reach_for(item)
		t += await _tick
	if not is_instance_valid(to) or not is_instance_valid(from):
		return # whoever had the box took it along
	to.carry(item, _lap(to, 0.7, 0.6), "sides")
	from.nod(0.12)
	await _for(0.3)
	if not is_instance_valid(to):
		return
	to.carry(item, _lap(to), "sides")
	from.nod(0.0)
	from.watch(to)
	await _for(0.3)

## Drinks from what is in the hand. The head goes back further as it empties.
func _sip(p: Node3D, times: int, side := "Right", rest_at := Vector3(-0.12, 0.62, 0.52)) -> void:
	var item: Node3D = p._items.get(side)
	for i in times:
		if not is_instance_valid(p):
			return
		var low := float(i + 1) / times
		p.sip(0.1, side)
		await _for(0.5)
		if not is_instance_valid(p):
			return
		p.sip(0.5 + 0.55 * low, side)
		p.nod(-0.1 - 0.16 * low)
		var t := 0.0
		while t < 0.75 and not _skip:
			t += await _tick
			_use(item, 1.0 - (i + smoothstep(0.2, 0.75, t)) / times)
		if not is_instance_valid(p):
			return
		p.nod(0.0)
		p.reach(Vector3(rest_at.x if side == "Right" else -rest_at.x, p.height() * rest_at.y, rest_at.z) + p.drop(), side)
		await _for(0.55)

## Eats what is in the right hand, bite by bite, and chews.
func _eat(p: Node3D, times: int) -> void:
	var item: Node3D = p._items.get("Right")
	for i in times:
		p.sip()
		p.nod(0.07)
		await _for(0.55)
		_use(item, 1.0 - float(i + 1) / times)
		await _for(0.12)
		p.nod(0.0)
		p.reach(_front(p, 0.5, 0.6))
		p.chew(true)
		await _for(0.75)
		p.chew(false)

## Eats from a bowl in the left hand with chopsticks, and drinks what is left.
func _slurp(p: Node3D, bowl: Node3D, times: int, broth := true) -> void:
	p.hold(bowl, "Left")
	var tall: float = p.height()
	var low: Vector3 = Vector3(0.06, tall * 0.655, 0.52) + p.drop()
	p.reach(low, "Left")
	var sticks := _thing("sticks")
	p.hold(sticks)
	var bite: Node3D = sticks.get_node("Bite")
	p.watch(null)
	for i in times:
		p.nod(0.2)
		p.reach(low + Vector3(-0.24, 0.42, 0.06))
		await _for(0.4)
		p.reach(low + Vector3(-0.2, 0.33, 0.06))
		await _for(0.3)
		bite.visible = true
		_use(bowl, 1.0 - 0.75 * float(i + 1) / times)
		p.sip()
		p.nod(0.14)
		await _for(0.55)
		bite.visible = false
		p.chew(true)
		p.reach(low + Vector3(-0.26, 0.4, 0.1))
		p.nod(0.02)
		await _for(0.55)
		p.chew(false)
	p.reach(null)
	_drop(p)
	if not broth:
		return
	p.sip(0.15, "Left")
	await _for(0.5)
	p.sip(0.75, "Left")
	p.nod(-0.2)
	await _for(0.45)
	_use(bowl, 0.0)
	await _for(0.45)
	p.nod(0.0)
	p.reach(low, "Left")
	await _for(0.4)

func _put_away(p: Node3D, side: String) -> void:
	p.reach(null, side)
	var item: Node3D = p.hold(null, side)
	if item and is_instance_valid(item):
		item.queue_free()

func _drop(p: Node3D) -> void:
	var item: Node3D = p.hold(null)
	if item and is_instance_valid(item):
		item.queue_free()

# ---------- scenes ----------
func _shake() -> void:
	_approach(1.55)
	await _until_there()
	if not is_instance_valid(other):
		return
	if main.player.global_position.distance_to(other.global_position) > 1.8: # something stands between them
		other.act("Wave")
		main.player.act("Wave")
		await _for(1.4)
		return
	main.player.act("Handshake")
	other.act("Handshake")
	var left := 1.9
	while left > 0.0 and not _skip and is_instance_valid(other):
		Talk.shake(main.player, other, left)
		left -= await _tick
	if is_instance_valid(other):
		Talk.release(main.player, other)

func _chat(_thing_: String, line: String) -> void:
	_say("", ASKS.pick_random())
	main.player.act("Talk with gestures")
	await _for(2.0)
	main.player.act("")
	_say(_name(), line)
	other.act("Talk with gestures")
	await _for(maxf(2.4, line.length() * 0.055))
	_say("", "")
	main.player.act("Laugh")
	other.act("Laugh" if randf() < 0.6 else "Thumbs up")
	await _for(1.7)

## A present: brought out from behind the back, handed over, unwrapped, looked at from close by and pocketed.
func _gift(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	var id: String = who.get("id", "")
	var bond: float = main.st.bond(id)
	var gift := Gifts.wrapped(id)
	gift.visible = false # until the hand is behind the back
	me.hold(gift)
	me.reach(Vector3(-0.5, me.height() * 0.42, -0.25))
	_approach(1.5)
	await _until_there()
	await _for(0.3)
	await _beside(1.5)
	if not is_instance_valid(other):
		return
	_zoom = 0.72
	me.hold(null)
	me.add_child(gift)
	gift.position = Vector3(-0.45, me.height() * 0.44, -0.3)
	gift.visible = true
	me.carry(gift, _lap(me, 0.66, 0.6))
	other.act("")
	other.watch(gift)
	await _for(0.55)
	await _pass_box(me, other, gift)
	if _skip or not is_instance_valid(other):
		return
	# a look at the wrapping, a look at who brought it
	other.nod(0.12)
	await _for(0.35)
	other.nod(0.0)
	other.watch(me)
	await _for(0.4)
	other.watch(gift)
	main.audio.beep(660, 0.1)
	var paper := _glitter(gift, 12)
	_zoom = 0.58
	var t := 0.0
	while t < 1.0 and not _skip and is_instance_valid(gift):
		t = minf(1.0, t + (await _tick) / 1.4)
		if is_instance_valid(gift):
			Gifts.unwrap(gift, t)
			_drift(paper, t)
	if _skip or not is_instance_valid(other):
		return
	main.audio.beep(990, 0.14)
	other.carry(gift, _lap(other, 0.6, 0.7))
	_say(_name(), THANKS.get(id, "For me?"))
	me.nod(0.08)
	await _for(1.0)
	if not is_instance_valid(other):
		return
	other.watch(me)
	other.nod(0.1)
	await _for(0.45)
	if not is_instance_valid(other):
		return
	other.nod(0.0)
	await _for(0.55)
	if _skip or not is_instance_valid(other):
		return
	# into the pocket
	me.nod(0.0)
	_zoom = 0.8
	other.let_go()
	other.hold(gift)
	other.reach(Vector3(-0.42, other.height() * 0.46, 0.05))
	t = 0.0
	while t < 0.45 and not _skip and is_instance_valid(gift):
		t += await _tick
		if is_instance_valid(gift):
			gift.scale = Vector3.ONE * maxf(0.001, 1.0 - smoothstep(0.2, 0.45, t))
	if not is_instance_valid(other):
		return
	other.reach(null)
	_drop(other)
	if bond >= 60 and not _skip:
		_say("", "")
		await _hug("", "")
	else:
		await _apart()
		if not is_instance_valid(other):
			return
		other.act("Clap" if bond >= 30 else "Bow")
		me.act("Laugh" if bond >= 30 else "Thumbs up")
		await _for(1.7)

## Scraps of light that come off the paper. They belong to the present, so they go when it goes.
func _glitter(on: Node3D, n: int) -> Node3D:
	var all := Node3D.new()
	on.add_child(all)
	for i in n:
		var bit := M.add(all, M.sphere(0.014 + 0.006 * (i % 3)), M.neon(Gifts.RIBBON if i % 2 else Color("35f2e0"), 2.5), Vector3.ZERO, false)
		bit.scale = Vector3.ONE * 0.001
	return all

func _drift(all: Node3D, t: float) -> void:
	if not is_instance_valid(all):
		return
	for i in all.get_child_count():
		var u := clampf(t * 1.35 - 0.12 - 0.02 * i, 0.0, 1.0)
		var a := i * 2.4 + u * 1.5
		all.get_child(i).position = Vector3(cos(a), 0, sin(a)) * (0.12 + 0.3 * u) + Vector3(0, 0.05 + u * (0.35 + 0.06 * (i % 4)), 0)
		all.get_child(i).scale = Vector3.ONE * maxf(0.001, sin(u * PI))

# ---------- the parcel ----------
## What people say at their door, by how much time was left.
const EARLY := ["Already? I only just ordered it.", "That was quick. Did you fly?", "My noodles are not even cold yet."]
const DOOR := ["Finally, my rice cooker.", "Is it heavy? It should be heavy.", "Oh! The fan belt. Bless you.", "You did not shake it, did you?", "This is for my neighbour. I will be nosy.",
	"I forgot I ordered this.", "Careful. It bites. I am joking.", "Dry, even. You are good at this."]
const LATE := ["One more minute and I would have cancelled.", "Breathe. You made it.", "Cutting it fine, courier."]

var _client: Node3D # who takes the parcel, while they are out on the street

## The end of a delivery: whoever lives there steps out and takes the parcel. It is paid for already. `done` runs when it is over.
func deliver(key: String, left: float, done: Callable) -> void:
	var me: Node3D = main.player
	if active or other or stage or _client:
		done.call()
		return
	var spot := _doorstep(key)
	_client = Person.new()
	var kit := RandomNumberGenerator.new()
	kit.seed = hash(key) # the same door, the same person
	main.add_child(_client)
	_client.setup(Person.CROWD[kit.randi() % Person.CROWD.size()], Color.from_hsv(kit.randf(), kit.randf_range(0.15, 0.5), kit.randf_range(0.25, 0.6)), Color("ffc04d"))
	_client.visible = false
	_client.position = spot[0]
	other = _client
	who = {}
	_begin()
	me.watch(null)
	me.face(null)
	var parcel := _thing("parcel")
	parcel.visible = false # until it is dark
	me.carry(parcel, _lap(me))
	await _fade(1.0)
	if is_instance_valid(parcel):
		parcel.visible = true
	await _hand_over(spot[0], spot[1], left)
	_end()
	me.rest()
	other = null
	_side = Vector3.ZERO
	_mix = 0.0
	_last = []
	if is_instance_valid(_client):
		_client.queue_free()
	_client = null
	done.call()

func _hand_over(door: Vector3, step: Vector3, left: float) -> void:
	var me: Node3D = main.player
	var out := (step - door).normalized()
	_client.visible = true
	_client.rotation.y = atan2(out.x, out.z)
	if not _skip:
		me.global_position = Vector3(step.x, me.global_position.y, step.z)
		me.rotation.y = atan2(-out.x, -out.z)
		main._focus = me.global_position
	_begin_watching()
	_side = Vector3.ZERO
	_last = []
	_mix = 1.0
	_cut = true
	_zoom = 0.72
	main.audio.beep(660, 0.12)
	await _for(0.15)
	main.audio.beep(520, 0.2)
	await _fade(0.0)
	_client.go(door + out * maxf(0.0, step.distance_to(door) - 1.5))
	await _until_there()
	var parcel: Node3D = me._load
	await _pass_box(me, _client, parcel)
	main.audio.beep(880, 0.25)
	if _skip:
		return
	_say("", (LATE if left < 6.0 else (EARLY if left > 25.0 else DOOR)).pick_random())
	_client.nod(0.15)
	await _for(0.5)
	_client.nod(0.0)
	_client.watch(me)
	me.nod(0.12)
	await _for(0.35)
	me.nod(0.0)
	await _for(0.8)
	# back inside with it
	_client.watch(null)
	_client.face(null)
	_client.go(door)
	me.act("Wave")
	await _for(0.85)
	await _fade(1.0)
	_say("", "")
	_client.visible = false
	me.face(null)
	me.watch(null)
	me.rotation.y = atan2(out.x, out.z) # ready to walk on, with the door behind
	main.yaw = me.rotation.y + PI
	_side = Vector3.ZERO
	_mix = 0.0
	_last = []
	me.act("")
	await _fade(0.0)

## Where the door of an address is and where the courier stands before it.
func _doorstep(key: String) -> Array:
	var door: Vector3 = main.City.door(key)
	var here: Vector3 = main.player.global_position
	var out := Vector3(0, 0, 1)
	if key.begins_with("#"):
		out = main.city.doors[key.substr(1)].out
	elif key.begins_with("@"): # no door here: they come from the side of the sight
		out = Vector3(here.x - door.x, 0, here.z - door.z).normalized()
		if out == Vector3.ZERO:
			out = Vector3(0, 0, 1)
	if main.city.blocked(door.x, door.z, 0.7):
		door = main.city.free_spot(door)
	for i in 12: # as close to the wall as somebody can stand
		var closer := door - out * 0.1
		if key.begins_with("@") or main.city.blocked(closer.x, closer.z, 0.7):
			break
		door = closer
	for far in [2.3, 1.9, 1.5]:
		for i in 9: # straight ahead first, then more and more to a side
			var way := out.rotated(Vector3.UP, ceilf(i * 0.5) * (1.0 if i % 2 else -1.0) * PI / 8.0)
			var step: Vector3 = door + way * far
			var clear := true
			for k in 4:
				var at: Vector3 = door.lerp(step, (k + 1) / 4.0)
				clear = clear and not main.city.blocked(at.x, at.z, 0.7)
			for c in main.contacts:
				clear = clear and c.node.position.distance_to(step) > 1.2 and c.node.position.distance_to(door) > 1.2
			if clear:
				return [door, step]
	return [door, here if here.distance_to(door) > 1.0 else main.city.free_spot(door + out * 1.5)]

func _hang(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	_say("", who.get("hang", TRAM))
	me.act("Point")
	await _for(0.5)
	other.act("Thumbs up")
	await _for(1.0)
	me.act("")
	other.act("")
	# off side by side, wherever there is room
	var home := [me.global_position, other.global_position]
	var between := (home[1] - home[0]) as Vector3
	var best := Vector3.ZERO
	var most := 0.0
	for i in 16:
		var way := Vector3(sin(TAU * i / 16), 0, cos(TAU * i / 16))
		var free := 0.0
		while free < 7.0 and not main.blocked_for(me, home[0] + way * (free + 0.5)) and not main.blocked_for(other, home[1] + way * (free + 0.5)):
			free += 0.5
		var score := free - absf(way.dot(between.normalized())) * 3.0
		if score > most:
			most = score
			best = way * free
	if best != Vector3.ZERO:
		me.face(null)
		other.face(null)
		me.go(home[0] + best)
		other.go(home[1] + best)
	await _for(1.4)
	await _fade(1.0)
	for i in 2:
		var p: Node3D = [me, other][i]
		if is_instance_valid(p):
			p.go(home[i])
			p.hurry()
			p.face(home[1 - i])
			p.rotation.y = atan2(home[1 - i].x - home[i].x, home[1 - i].z - home[i].z)
	await _fade(0.0)
	me.act("Laugh")
	other.act("Laugh")
	await _for(1.8)

func _fade(to: float) -> void:
	var shade: ColorRect = main._shade
	while absf(shade.color.a - to) > 0.001 and not _skip:
		shade.color.a = move_toward(shade.color.a, to, (await _tick) * 2.6)
	shade.color.a = to if not _skip else 0.0

func _serve(thing: String, order := true) -> void:
	if order:
		main.player.act("Point")
		await _for(0.8)
	other.act("Use _ press", 1.4)
	await _for(0.9)
	other.act("")
	await _pass(other, main.player, _thing(thing))

func _meal(thing: String, _line: String) -> void:
	await _serve(thing)
	var me: Node3D = main.player
	_film_me(0.75, 2.9)
	if thing == "bowl":
		var bowl: Node3D = me.hold(null)
		if bowl and is_instance_valid(bowl):
			await _slurp(me, bowl, 3)
			_put_away(me, "Left")
	else:
		await _eat(me, 3)
		_put_away(me, "Right")
	_shot = []
	if other:
		me.watch(other)
	main.player.act("Thumbs up")
	other.act("Laugh")
	await _for(1.2)

func _drink(thing: String, line: String) -> void:
	await _serve(thing)
	_zoom = 0.75
	if thing == "glass":
		other.hold(_thing("glass"))
		_say(_name(), line)
		# glasses up
		main.player.reach(_front(main.player, 0.8, 0.78))
		other.reach(_front(other, 0.8, 0.78))
		await _for(1.0)
		_sip(other, 1)
	await _sip(main.player, 2)
	_put_away(main.player, "Right")
	_put_away(other, "Right")
	main.player.act("Laugh")
	await _for(1.0)

func _tea(thing: String, line: String) -> void:
	await _serve(thing, false)
	_zoom = 0.75
	other.hold(_thing(thing))
	_say("", line)
	other.act("Talk")
	await _sip(main.player, 1)
	other.act("")
	_sip(other, 1)
	await _sip(main.player, 1)
	await _for(0.4)
	_put_away(main.player, "Right")
	_put_away(other, "Right")
	main.player.act("Laugh")
	other.act("Laugh")
	await _for(1.5)

func _buy(thing: String, _line: String) -> void:
	await _serve(thing)
	other.act("Thumbs up")
	main.player.act("Look around" if thing == "" else "")
	await _for(0.9)

func _haggle(_thing_: String, line: String) -> void:
	main.player.act("Point")
	await _for(1.1)
	_say("", line)
	other.act("Talk with gestures")
	await _for(1.8)
	main.player.act("Talk with gestures")
	other.act("Laugh")
	await _for(1.7)
	other.act("Thumbs up")
	main.player.act("Laugh")
	await _for(1.2)

func _ask(_thing_: String, line: String) -> void:
	main.player.act("Talk")
	await _for(1.5)
	main.player.act("")
	_say("", line)
	other.act("Talk with gestures")
	await _for(2.2)
	main.player.act("Thumbs up")
	other.act("")
	await _for(1.0)

func _work(_thing_: String, line: String) -> void:
	_say("", line)
	other.act("Point")
	await _for(1.0)
	main.player.act("Use _ press")
	other.act("Use _ press", 0.9)
	await _for(1.8)
	main.player.act("Write on the board", 1.5)
	other.act("Use _ press", 1.1)
	await _for(1.7)
	other.act("Clap")
	main.player.act("Thumbs up")
	await _for(1.2)

func _crates(_thing_: String, line: String) -> void:
	var me: Node3D = main.player
	_say("", line)
	other.act("Point")
	me.act("Pick up (ground)", 1.6)
	await _for(1.0)
	var crate := _thing("crate")
	me.hold(crate)
	await _for(1.0)
	me.act("Carry idle")
	await _for(0.9)
	me.act("Put down _ drop (ground)", 1.6)
	await _for(1.1)
	_drop(me)
	other.act("Clap")
	await _for(1.1)

func _incense(_thing_: String, _line: String) -> void:
	# side by side, towards the altar
	for p in [main.player, other]:
		p.watch(null)
		p.face(p.global_position + Vector3(0, 0, -5))
	main.player.hold(_thing("incense"))
	main.player.reach(_front(main.player, 0.55, 0.72))
	await _for(1.3)
	main.player.act("Bow")
	other.act("Bow")
	await _for(2.3)
	_drop(main.player)

func _mingle(_thing_: String, line: String) -> void:
	await _shake()
	_say("", line)
	other.act("Talk with gestures")
	await _for(1.8)
	main.player.act("Laugh")
	other.act("Laugh")
	await _for(1.3)
	await _both(7.0, "Groove", 1.0)

func _deal(thing: String, _line: String) -> void:
	await _shake()
	await _pass(other, main.player, _thing(thing))
	main.player.act("Cheer")
	other.act("Clap")
	await _for(2.0)

func _implant(_thing_: String, line: String) -> void:
	await _beside(1.35)
	_say("", line)
	main.player.reach(_front(main.player, 0.6, 0.6), "Left")
	for i in 3:
		if not is_instance_valid(other):
			return
		other.reach(other.to_local(main.player.hand("Left")) + Vector3(0.03, 0.12 + 0.06 * (i % 2), -0.05))
		main.audio.beep(520 + i * 140, 0.08)
		await _for(0.8)
	other.reach(null)
	main.player.reach(null, "Left")
	await _for(0.4)
	other.act("Thumbs up")
	main.player.act("Look around", 1.6)
	await _for(1.6)

func _rent(thing: String, _line: String) -> void:
	await _buy("card", "")
	var clerk := other
	if is_instance_valid(clerk):
		clerk.act("")
	main.player.act("")
	_drop(main.player)
	await _night(main.room.cabin, int(thing), true)

func _sleep(thing: String, _line: String) -> void:
	await _night(stage, int(thing), false)

## The player lies down in a bed, time passes, and they get up again. `cut` starts and ends in the dark, for a
## bed that is not in the room the player stands in.
func _night(bed: Dictionary, mins: int, cut: bool) -> void:
	var me: Node3D = main.player
	var from := me.global_transform
	var at: Transform3D = bed.at # origin: middle of the bed at floor height, z towards the feet
	var middle: float = bed.pillow + 1.11 # where the hips lie
	var place := at.translated_local(Vector3(bed.side, bed.top, middle))
	var beside := at * Vector3(bed.edge + 0.4, 0, middle)
	beside.y = from.origin.y
	var out := beside + at.basis.x
	me.watch(null)
	me.face(null)
	if cut:
		await _fade(1.0)
		_cut = true
		me.global_transform = place
	_shot = [at * bed.cam[0], at * bed.cam[1]]
	if not cut:
		me.go(beside)
		await _until_there()
		me.face(out)
		await _for(0.35)
		me.face(null)
	var body: RefCounted = me.bedtime(bed.edge - bed.side, bed.top)
	var quilt: Node3D = bed.quilt
	me.give(body, 0.4)
	me.global_transform = place
	body.take("in", body.SAT + 1.5 if cut else 0.0)
	if cut:
		await _fade(0.0)
	while not body.done() and not _skip:
		await _lie(body, quilt, middle)
		if body.t > body.IN - 0.5:
			me.sleep(true)
	me.sleep(true)
	body.take("back")
	# the night goes by
	var now: float = main.st.s.min
	var long := 5.6 if mins > 150 else 3.2
	var t := 0.0
	var close := [_shot[0].lerp(_shot[1], 0.27) + Vector3(0, 0.15, 0), _shot[1].lerp(at * Vector3(bed.side, bed.top, bed.pillow + 0.6), 0.6)]
	if not _skip:
		_shot = close
	while t < long and not _skip:
		if t > 1.0 and body.way == "back" and mins > 150 and t < 3.0:
			body.take("side")
		elif t > 3.9 and body.way == "side":
			body.take("back")
		main._shade.color.a = 0.42 * smoothstep(0.0, 0.7, t) * (1.0 - smoothstep(long - 0.8, long, t))
		_say("", _hour(now + mins * smoothstep(0.08, 0.92, t / long)))
		t += await _lie(body, quilt, middle)
	main._shade.color.a = 0.0
	_say("", "")
	me.sleep(false)
	body.take("out")
	_shot = [at * bed.cam[0], at * bed.cam[1]]
	while not body.done() and not _skip and not (cut and body.t > 2.4):
		await _lie(body, quilt, middle)
	if cut:
		await _fade(1.0)
		_shot = []
		_cut = true
	quilt.fold()
	me.tuck_skirt()
	me.act("")
	me.give(null, 0.0 if cut or _skip else 0.4)
	if cut or _skip:
		me.global_transform = from
	else:
		me.global_transform = Transform3D(Basis(Vector3.UP, atan2(out.x - beside.x, out.z - beside.z)), beside)
	if cut and other:
		_begin_watching()
	_shot = []
	await _fade(0.0)
	if not cut and not _skip:
		me.face(null)
		me.go(from.origin)
		await _until_there()
		me.act("Look around", 1.5)
		await _for(0.8)
	me.global_transform = from

## One moment in bed: the quilt follows the hands and the body.
func _lie(body: RefCounted, quilt: Node3D, middle: float) -> float:
	var me: Node3D = main.player
	var dt: float = await _tick
	if is_instance_valid(quilt) and is_instance_valid(me):
		quilt.lie_over(me, middle, body.cover * me.scaled(), body.tucked, body.breath)
	return dt

# ---------- alone ----------
## Puts the camera in front of the player and to one side, or behind them to share the view.
func _film_me(side := 0.6, far := 3.3, high := 1.95, at := 1.75) -> void:
	var me: Node3D = main.player
	var ahead := Vector3(sin(me.rotation.y), 0, cos(me.rotation.y))
	if stage.has("look"):
		ahead = stage.look - me.global_position
		ahead.y = 0.0
		ahead = ahead.normalized()
	var middle := me.global_position + Vector3(0, at, 0)
	var best := 0.0
	for turn in [side, -side, side * 1.6, -side * 1.6, side * 2.4, -side * 2.4]:
		var way := (ahead.rotated(Vector3.UP, turn) + Vector3(0, (high - at) / far, 0)).normalized()
		var free: float = minf(main.clear_view(middle, way, far), far)
		if free > best + 0.25:
			best = free
			_shot = [middle + way * free, middle]
	# to the other side of the player with a cut: gliding there would go through them
	var cam: Camera3D = main.cam
	var here := cam.global_position - middle
	var there: Vector3 = _shot[0] - middle if _shot else here
	if Vector2(here.x, here.z).normalized().dot(Vector2(there.x, there.z).normalized()) < -0.2:
		_mix = 1.0
		_cut = true
		_jumped = true

var _jumped := false

func _face_stage() -> void:
	main.player.face(stage.get("look", main.player.global_position + main.player.global_basis.z * 5.0))

## Dinner out of a tube, standing in the kitchen.
func _paste(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	_face_stage()
	_film_me(2.0)
	await _for(0.4)
	me.act("Use _ press", 1.3)
	await _for(0.95)
	me.act("")
	var tube := _thing("tube")
	me.hold(tube)
	me.reach(_front(me, 0.5, 0.62))
	me.face(me.global_position + (_shot[0] - me.global_position).rotated(Vector3.UP, -0.45))
	await _for(0.8)
	for i in 3: # squeezed from the bottom, without joy
		me.sip(1.1)
		me.nod(-0.06)
		await _for(0.6)
		_use(tube, 1.0 - (i + 1) / 3.0)
		await _for(0.3)
		me.reach(_front(me, 0.5, 0.6))
		me.nod(0.1)
		me.chew(true)
		await _for(0.8)
		me.chew(false)
	_put_away(me, "Right")
	me.nod(0.22) # the sigh
	await _for(0.8)
	me.nod(0.0)
	await _for(0.3)
	_shot = []

## Something from a vending machine: pick, pay, take it out of the slot and finish it right there.
func _vend(thing: String, _line: String) -> void:
	var me: Node3D = main.player
	var f: Transform3D = stage.machine
	stage.look = Vector3(f.origin.x, 0, f.origin.z)
	me.go(stage.stand)
	_face_stage()
	await _until_there()
	_film_me(-2.2, 3.4, 2.3, 1.75) # from the side of the hand that reaches
	await _for(0.35)
	for k in 2: # the number, and then the reader
		me.reach(_at_machine(f, Vending.KEYS - Vector3(0, 0.22 * k, 0)))
		await _for(0.5)
		main.audio.beep([880, 1175][k], 0.08)
		await _for(0.2)
	me.reach(_front(me, 0.4, 0.5))
	await _for(0.45)
	var item := _thing(thing)
	main.add_child(item)
	item.global_transform = f * Transform3D(Basis(Vector3.BACK, 1.4), Vending.SLOT)
	main.audio.beep(196, 0.07)
	me.nod(0.3)
	me.reach(_at_machine(f, Vending.SLOT + Vector3(0, 0.05, 0.02)))
	await _for(0.75)
	me.hold(item)
	me.reach(_front(me, 0.5, 0.6))
	me.nod(0.0)
	# turned half to the camera for the best part
	var turned := me.global_position + f.basis.z.rotated(Vector3.UP, 0.75 if _shot and (_shot[0] - me.global_position).dot(f.basis.x) > 0.0 else -0.75) * 5.0
	me.face(turned)
	if stage:
		stage.look = turned
	await _for(0.55)
	_film_me(0.35, 2.7, 1.95, 1.8)
	await _for(0.45)
	match thing:
		"crisps":
			me.hold(null)
			me.reach(null)
			me.hold(item, "Left")
			me.reach(Vector3(0.12, me.height() * 0.56, 0.5), "Left")
			await _for(0.45)
			for i in 3:
				me.reach(Vector3(0.06, me.height() * 0.62, 0.5))
				await _for(0.4)
				me.hold(_thing("crisp"))
				me.sip()
				await _for(0.5)
				_drop(me)
				me.reach(_front(me, 0.45, 0.58))
				me.chew(true)
				await _for(0.5)
				me.chew(false)
			_put_away(me, "Left")
		"bar", "bun":
			await _eat(me, 3)
		_:
			await _sip(me, 3)
	_put_away(me, "Right")
	me.nod(0.1)
	await _for(0.35)
	me.nod(0.0)
	await _for(0.25)
	_shot = []

## A spot on a machine as the player in front of it would reach for it.
func _at_machine(f: Transform3D, spot: Vector3) -> Vector3:
	var me: Node3D = main.player
	return Transform3D(Basis(Vector3.UP, atan2(-f.basis.z.x, -f.basis.z.z)), me.global_position).affine_inverse() * (f * spot)

## Dinner by drone: it comes in over the kitchen island and lets the box down into the player's hands.
func _dinner(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	_face_stage()
	_film_me(0.75, 4.2, 2.3, 1.95)
	var ahead: Vector3 = (stage.look - me.global_position).normalized()
	var over := me.global_position + ahead * 1.05 + Vector3(0, 2.75, 0)
	var drone := _drone()
	main.add_child(drone)
	var box := _thing("box")
	drone.add_child(box)
	box.position = Vector3(0, -0.32, 0)
	var t := 0.0
	while t < 1.6 and not _skip:
		t += await _tick
		var k := smoothstep(0.0, 1.0, minf(t / 1.6, 1.0))
		drone.global_position = (over + ahead * 5.0 + Vector3(0, 1.6, 0)).lerp(over, k) + Vector3(0, sin(t * 5.0) * 0.03, 0)
		drone.rotation.x = -0.3 * (1.0 - k)
		me.nod(-0.12)
	for side in ["Left", "Right"]:
		me.reach(Vector3(0.17 if side == "Left" else -0.17, me.height() * 0.68, 0.78), side)
	await _for(0.55)
	t = 0.0
	while t < 0.6 and not _skip:
		t += await _tick
		drone.global_position = over - Vector3(0, 0.42 * smoothstep(0.0, 0.6, t), 0)
	me.nod(0.0)
	drone.remove_child(box)
	me.reach(null)
	me.act("")
	main.audio.beep(1320, 0.15)
	var leave := func() -> void:
		var s := 0.0
		while s < 1.4 and not _skip and is_instance_valid(drone):
			s += await _tick
			if is_instance_valid(drone):
				drone.global_position += (ahead * 5.0 + Vector3(0, 2.0, 0)) * 0.02 * s * 2.0
		if is_instance_valid(drone):
			drone.queue_free()
	leave.call()
	_film_me(0.75, 3.0)
	await _slurp(me, box, 3, false)
	_put_away(me, "Left")
	me.act("Thumbs up")
	await _for(1.0)
	if is_instance_valid(drone):
		drone.queue_free()
	_shot = []

func _drone() -> Node3D:
	var n := Node3D.new()
	var dark := M.pbr(Color("22262c"), 0.35, 0.6)
	M.add(n, M.rounded_box(0.42, 0.14, 0.42, 0.1, 0.04), dark, Vector3.ZERO)
	M.add(n, M.rounded_box(0.2, 0.03, 0.02, 0.01), M.neon(Color("35f2e0"), 4), Vector3(0, 0.02, -0.215))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var arm := M.add(n, M.cylinder(0.018, 0.018, 0.36, 6), dark, Vector3(x * 0.27, 0.05, z * 0.27))
			arm.rotation = Vector3(z * PI * 0.5, x * z * PI * 0.25, 0)
			M.add(n, M.cylinder(0.2, 0.2, 0.008, 18), _clear(), Vector3(x * 0.38, 0.11, z * 0.38), false)
			M.add(n, M.sphere(0.02), M.neon(Color("ff3d5a") if x < 0 else Color("40ff90"), 4), Vector3(x * 0.38, 0.05, z * 0.38))
	return n

func _arcade(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	me.go(stage.stand)
	_face_stage()
	await _until_there()
	_film_me(2.3, 3.0, 2.2, 1.8)
	var t := 0.0
	var next := 0.0
	me.nod(0.08)
	while t < 4.2 and not _skip:
		var dt: float = await _tick
		t += dt
		next -= dt
		me.reach(Vector3(0.24 + 0.05 * sin(t * 9.0), 1.72, 0.8 + 0.04 * cos(t * 7.0)), "Left")
		me.reach(Vector3(-0.2 + 0.05 * sin(t * 3.0), 1.68 - (0.05 if fmod(t, 0.26) < 0.13 else 0.0), 0.8))
		if next < 0.0:
			next = randf_range(0.18, 0.45)
			main.audio.beep([523, 659, 784, 1047].pick_random(), 0.06)
	me.nod(0.0)
	me.reach(null, "Left")
	me.reach(null)
	me.act("Cheer")
	main.audio.beep(1568, 0.3)
	await _for(1.3)
	me.act("")
	await _for(0.3)
	_shot = []

## The lever, the reels, and what they stop on. venues.gd has drawn it already.
func _slot(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	var slot: Node3D = main.room.slots[stage.slot]
	var f: Transform3D = slot.global_transform
	var faces: Array = main.venues.draw_lever()
	slot.audio = main.audio
	slot.clear()
	me.go(stage.stand)
	_face_stage()
	_shot = [f * Vector3(-1.75, 2.75, 2.9), f * Vector3(0.15, 2.0, 0.3)]
	await _until_there()
	await _for(0.2)
	if _skip:
		slot.hurry(faces)
		return
	slot.pull(me)
	await _for(1.0)
	if _skip:
		slot.hurry(faces)
		return
	_shot = [f * Vector3(-0.5, 2.5, 1.45), f * Vector3(0.05, 2.13, 0.4)]
	var left: float = slot.spin(faces) + 0.25
	await _for(left)
	if _skip:
		slot.hurry(faces)
		return
	if faces == [0, 0, 0]:
		main.audio.tap("win")
		slot.jackpot()
		await _for(1.1)
		_shot = [f * Vector3(-2.0, 2.3, 2.3), f * Vector3(0.1, 1.9, 0.6)]
		me.act("Cheer")
		await _for(2.0)
	else:
		me.act("Look around", 1.3)
		await _for(0.9)
	me.act("")
	await _for(0.2)

func _wash(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	me.go(stage.stand)
	_face_stage()
	await _until_there()
	_film_me(2.2, 3.4)
	await _for(0.3)
	me.act("Use _ press", 1.2)
	await _for(1.2)
	main.audio.beep(660, 0.12)
	me.act("Look around", 1.3)
	await _for(1.8)
	await _fade(1.0)
	me.act("Texting")
	await _for(0.2)
	await _fade(0.0)
	await _for(1.6)
	me.act("")
	await _for(0.3)
	_shot = []

func _doze(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	_face_stage()
	_film_me(0.5, 2.9)
	await _for(0.5)
	me.sleep(true)
	var t := 0.0
	while t < 3.4 and not _skip:
		t += await _tick
		me.nod(0.1 + 0.22 * fmod(t, 1.7) / 1.7 if t < 3.2 else -0.05) # drops, and jerks awake
	me.sleep(false)
	me.nod(0.0)
	me.act("Look around", 1.5)
	await _for(1.1)
	_shot = []

## A shower. The camera only sees it with a solid square over the body, which is there before the clothes are off and
## goes after they are back on; and what is worn under it is plain swimwear, never nothing.
func _shower(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	var from := me.global_transform
	var tall: float = me.height()
	var bare := State.bathing(main.st.s)
	Person.fetch(bare)
	await _fade(1.0)
	while not Person.fetched(bare) and not _skip:
		await _tick
	var out: Vector3 = stage.view - stage.stand
	out.y = 0.0
	out = out.normalized()
	var spot := Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), stage.stand)
	var censor := _censor(tall)
	var water := _water(stage.head, stage.stand.y, stage.wide)
	for look in stage.wet:
		look.set_shader_parameter("wet", 1.0)
	var dry: Array = stage.wet
	if not _skip:
		me.global_transform = spot
		me.setup(bare, Color.WHITE, Color("35f2e0"))
		me.act("")
		me.face(null)
		_shot = [stage.view, stage.stand + Vector3(0, 1.75, 0)]
		_cut = true
		_mix = 1.0
		main.audio.shower(true)
	_over(censor, me)
	await _fade(0.0)
	var t := 0.0
	while t < 8.6 and not _skip:
		if t < 1.4: # face up into the water
			me.nod(-0.32)
		elif t < 4.2: # hair
			me.nod(0.14)
			for side in ["Left", "Right"]:
				var x := 0.19 if side == "Left" else -0.19
				var round_ := t * 9.0 + (0.0 if side == "Left" else PI)
				me.reach(Vector3(x + 0.035 * cos(round_), tall * 0.965 + 0.05 * sin(round_), 0.04 + 0.05 * sin(round_ * 0.5)), side)
		elif t < 6.3: # turns round, and does the shoulders
			me.nod(0.08)
			me.face(stage.stand - out.rotated(Vector3.UP, 0.5) * 5.0)
			var stroke := 0.5 - 0.5 * cos((t - 4.2) * 6.0)
			me.reach(Vector3(0.36, lerpf(tall * 0.83, tall * 0.68, stroke), 0.2), "Right")
			me.reach(null, "Left")
		elif t < 7.9: # back again, and the face
			me.face(stage.stand + out * 5.0)
			var up := 0.5 - 0.5 * cos((t - 6.9) * 5.5) if t > 6.9 else 0.0
			me.nod(-0.12)
			for side in ["Left", "Right"]:
				me.reach(Vector3(0.09 if side == "Left" else -0.09, lerpf(tall * 0.9, tall * 0.975, up), lerpf(0.3, 0.2, up)), side)
		else:
			me.nod(0.1)
			for side in ["Left", "Right"]:
				me.reach(null, side)
		t += await _tick
		_over(censor, me)
	await _fade_with(1.0, censor)
	main.audio.shower(false)
	for side in ["Left", "Right"]:
		me.reach(null, side)
	me.nod(0.0)
	main.dress()
	me.face(null)
	me.global_transform = from
	water.queue_free()
	for look in dry:
		look.set_shader_parameter("wet", 0.0)
	censor.queue_free()
	_shot = []
	_mix = 0.0
	_last = []
	await _fade(0.0)
	if not _skip:
		me.act("Look around", 1.5)
		await _for(0.9)

func _fade_with(to: float, censor: Node3D) -> void:
	var shade: ColorRect = main._shade
	while absf(shade.color.a - to) > 0.001 and not _skip:
		shade.color.a = move_toward(shade.color.a, to, (await _tick) * 2.6)
		_over(censor, main.player)
	shade.color.a = to if not _skip else 0.0

## A solid square that hides somebody from the collarbones to the knees, from wherever the camera is.
func _censor(tall: float, share := 0.53) -> MeshInstance3D:
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/censor.gdshader")
	look.set_shader_parameter("side", tall * share)
	var node := M.add(main, card, look, Vector3.ZERO, false)
	node.name = "Censor"
	node.extra_cull_margin = 4.0
	return node

func _over(censor: Node3D, p: Node3D) -> void:
	if is_instance_valid(censor) and is_instance_valid(p):
		censor.global_position = p.bone("Hips").lerp(p.bone("Neck"), 0.2) - Vector3(0, censor.get_meta("low", 0.0), 0)

## Falling water, rings on the wet floor, drops that jump up from it, and steam that gathers slowly.
func _water(head: Vector3, floor_: float, wide: float) -> Node3D:
	var root := Node3D.new()
	main.add_child(root)
	root.global_position = head
	var high := head.y - floor_
	for k in 3:
		var cone := CylinderMesh.new()
		cone.cap_top = false
		cone.cap_bottom = false
		cone.top_radius = wide * (0.92 - 0.3 * k)
		cone.bottom_radius = wide * (0.92 - 0.3 * k) + 0.2 - 0.05 * k
		cone.height = high
		cone.radial_segments = 28
		cone.rings = 1
		var wet := ShaderMaterial.new()
		wet.shader = preload("res://shaders/shower.gdshader")
		wet.set_shader_parameter("strength", 1.0 - 0.2 * k)
		wet.set_shader_parameter("jets", (26.0 + 40.0 * wide) * (1.0 - 0.25 * k))
		var fall := M.add(root, cone, wet, Vector3(0, -high * 0.5, 0), false)
		fall.rotation.y = k * 1.3
	var pool := PlaneMesh.new()
	pool.size = Vector2.ONE * (1.5 + wide * 1.6)
	var rings := ShaderMaterial.new()
	rings.shader = preload("res://shaders/puddle.gdshader")
	M.add(root, pool, rings, Vector3(0, 0.02 - high, 0), false)
	var splash := CPUParticles3D.new()
	splash.amount = 70
	splash.lifetime = 0.42
	splash.preprocess = 0.5
	splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	splash.emission_sphere_radius = wide + 0.22
	splash.direction = Vector3.UP
	splash.spread = 48.0
	splash.initial_velocity_min = 0.7
	splash.initial_velocity_max = 1.9
	splash.gravity = Vector3(0, -9.0, 0)
	var bead := SphereMesh.new()
	bead.radius = 0.011
	bead.height = 0.022
	bead.radial_segments = 6
	bead.rings = 3
	var shine := StandardMaterial3D.new()
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = Color(0.8, 0.93, 1.0, 0.55)
	bead.material = shine
	splash.mesh = bead
	splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(splash)
	splash.position = Vector3(0, 0.03 - high, 0)
	splash.scale = Vector3(1, 0.05, 1) # they start on the floor, not on a ball
	if main.room:
		for at in [Vector3(-0.55, 0.0, 0.3), Vector3(0.5, 0.0, -0.3), Vector3(0.1, 0.9, -0.5), Vector3(-0.2, 0.4, 0.6)]:
			var card := QuadMesh.new()
			card.size = Vector2.ONE
			card.center_offset = Vector3(0, 0.5, 0)
			var mist := ShaderMaterial.new()
			mist.shader = preload("res://shaders/steam.gdshader")
			mist.set_shader_parameter("noise", main.room.kit.noise)
			mist.set_shader_parameter("color", Color(0.85, 0.92, 0.96, 0.0))
			var cloud := M.add(root, card, mist, at + Vector3(0, -high, 0), false)
			cloud.scale = Vector3.ONE * (2.4 + at.y)
			cloud.extra_cull_margin = 2.0
			root.create_tween().tween_method(func(a: float): mist.set_shader_parameter("color", Color(0.85, 0.92, 0.96, a)), 0.05, 0.34, 6.0)
	return root

## Leaves a candle or a note at a sight in the open.
func _offer(thing: String, _line: String) -> void:
	var me: Node3D = main.player
	_face_stage()
	_film_me(0.9, 3.4)
	var item := _thing(thing)
	me.hold(item)
	me.reach(_front(me, 0.55, 0.64))
	me.nod(0.14)
	await _for(1.5)
	me.reach(null)
	me.nod(0.0)
	me.act("Put down _ drop (ground)", 1.3)
	await _for(1.15)
	var at: Transform3D = item.global_transform if item.is_inside_tree() else Transform3D()
	if me.hold(null) == item and not _skip:
		main.add_child(item)
		item.global_transform = Transform3D(Basis.IDENTITY, Vector3(at.origin.x, me.global_position.y + (0.09 if thing == "candle" else 0.05), at.origin.z))
		if thing == "note":
			item.rotation.x = -PI * 0.5
		get_tree().create_timer(40.0).timeout.connect(item.queue_free)
	else:
		item.queue_free()
	await _for(1.4)
	me.act("Bow", 1.2)
	await _for(1.8)
	_shot = []

## Takes in a view, seen over the player's shoulder.
func _behold(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	_face_stage()
	_film_me(2.75, 3.6, 2.6, 2.0)
	await _for(1.2)
	me.nod(-0.1)
	await _for(1.4)
	me.nod(0.0)
	me.act("Look around", 0.8)
	await _for(2.6)
	me.act("")
	await _for(0.3)
	_shot = []

func _breathe(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	_face_stage()
	_film_me(0.8, 3.0)
	await _for(0.5)
	me.sleep(true)
	for i in 2: # the arms come up a little with each breath
		me.nod(-0.24)
		for side in ["Left", "Right"]:
			me.reach(Vector3(0.62 if side == "Left" else -0.62, me.height() * 0.5, 0.3), side)
		await _for(1.3)
		me.nod(-0.05)
		for side in ["Left", "Right"]:
			me.reach(Vector3(0.45 if side == "Left" else -0.45, me.height() * 0.42, 0.2), side)
		await _for(1.0)
	me.sleep(false)
	me.reach(null, "Left")
	me.reach(null)
	me.nod(0.0)
	await _for(0.5)
	_shot = []

# ---------- an evening out ----------
## thing is a contact and a kind of room, such as "jinx|bar". The two travel there, sit down and raise a glass.
func _out(thing: String, _line: String) -> void:
	var me: Node3D = main.player
	var id := thing.get_slice("|", 0)
	var kind := thing.get_slice("|", 1)
	var c: Dictionary = main.Venues.NPCS.filter(func(n): return n.id == id)[0]
	if who.get("id", "") == id:
		_say("", "You and %s head out for the evening." % c.n)
		me.act("Point")
		await _for(0.6)
		other.act("Thumbs up")
		await _for(0.9)
	else:
		_say("", "You call %s. They are already on their way." % c.n)
		me.act("Phone call")
		await _for(1.6)
	await _fade(1.0)
	if leaving:
		return
	me.act("")
	if is_instance_valid(other):
		other.rest()
	# changing rooms ends whatever the player is in the middle of, and this must go on
	other = null
	stage = {}
	if main.room == null or main.room.kind != kind:
		main.enter_room(main.nearest(kind))
	var guest: Node3D = Person.new()
	main.room.welcome(guest)
	guest.setup(id, Color(c.j), Color("ffc04d"))
	main.traffic._no_gi(guest)
	other = guest
	who = c
	stage = main.room.booth
	_sit_down()
	_shot = stage.cam
	_cut = true
	await _for(0.3)
	await _fade(0.0)
	await _round("", Romance.SAYS[id].bar)

func _sit_down() -> void:
	for i in 2:
		var p: Node3D = [main.player, other][i]
		p.go(stage.seats[i].origin)
		p.hurry()
		p.face(null)
		p.global_transform = stage.seats[i]
		p.seated = true
	_begin_watching()

## Both stand beside the table again.
func _get_up() -> void:
	for i in 2:
		var p: Node3D = [main.player, other][i]
		if is_instance_valid(p):
			p.seated = false
			p.global_transform = stage.floor[i]

## The hands nearest each other: the player's left and the other one's right.
func _meet_hands(up: float, ahead: float, apart: float) -> void:
	var me: Node3D = main.player
	var a: Vector3 = me.global_position
	var b: Vector3 = other.global_position
	var middle: Vector3 = (a + b) * 0.5 + me.global_basis.z * ahead
	middle.y = up + a.y
	var way := (b - a).normalized() * apart
	me.reach(me.to_local(middle - way), "Left")
	other.reach(other.to_local(middle + way), "Right")

func _round(_thing_: String, line: String) -> void:
	var me: Node3D = main.player
	me.hold(_thing("glass"), "Left")
	other.hold(_thing("glass"))
	_say(_name(), line)
	_meet_hands(1.75, -0.35, 0.3)
	await _for(0.7)
	_meet_hands(1.95, -0.3, 0.09)
	await _for(0.4)
	main.audio.beep(1760, 0.25)
	await _for(0.5)
	if is_instance_valid(other):
		_sip(other, 1)
	await _sip(me, 1, "Left")
	_meet_hands(1.45, -0.1, 0.35)
	await _for(0.6)
	if is_instance_valid(other):
		me.act("Laugh")
		other.act("Laugh")
	await _for(1.2)

## Both dance the same for some beats, face to face. ahead: how many beats the other one is ahead, so that they go the same way.
func _both(beats: float, move: String, ahead: float, holding := false) -> void:
	var me: Node3D = main.player
	var left := beats
	while left > 0.0 and not _skip and is_instance_valid(other):
		me.dance(main.clock.beat, [move])
		other.dance(main.clock.beat, [move], ahead)
		if holding: # hand in hand, a little up and down with the steps
			var gap: float = me.global_position.distance_to(other.global_position)
			var over := sin(PI * 0.5 * (main.clock.beat + 0.3))
			for side in ["Left", "Right"]:
				var s := 1.0 if side == "Left" else -1.0
				var at: Vector3 = me.to_global(Vector3(0.44 * s + 0.1 * over, 1.62 + 0.07 * over * s, gap * 0.5))
				me.reach(me.to_local(at), side)
				other.reach(other.to_local(at), "Right" if side == "Left" else "Left")
		left -= (await _tick) * Dance.TEMPO
	if holding:
		_let_go()

## The nearest place with room for two to dance.
func _dance_floor(near: Vector3) -> Vector3:
	if main.room:
		for ring in 9:
			for k in 12:
				var at := near + Vector3(sin(TAU * k / 12), 0, cos(TAU * k / 12)) * ring * 0.4
				if not main.room.blocked(at, 1.9):
					return at
	return near

## The way from which nothing stands in front of somebody at this place, not even a table.
func _open_side(at: Vector3) -> Vector3:
	var best := Vector3.BACK
	var most := -INF
	for k in 16:
		var way := Vector3(sin(TAU * k / 16), 0, cos(TAU * k / 16))
		var free: float = minf(main.clear_view(at + Vector3(0, 2.0, 0), way, 5.4), 5.4)
		if main.room:
			for step in range(4, 20):
				if main.room.blocked(at + way * step * 0.25, 0.7):
					free -= 0.4
		if free > most:
			most = free
			best = way
	return best

## The other one turns once under the player's arm.
func _twirl(beats: float) -> void:
	var me: Node3D = main.player
	if not is_instance_valid(other):
		return
	other.face(null)
	var from: float = other.rotation.y
	var t := 0.0
	var middle: Vector3 = (me.global_position + other.global_position) * 0.5
	var apart: Vector3 = (other.global_position - me.global_position) * 0.5
	while t < beats and not _skip and is_instance_valid(other):
		var turn := smoothstep(0.8, beats - 0.6, t)
		var raised := smoothstep(0.0, 0.9, t) * (1.0 - smoothstep(beats - 0.6, beats, t))
		other.rotation.y = from + TAU * turn
		var gap := apart.normalized() * lerpf(apart.length(), 0.56, smoothstep(0.0, 1.0, t)) # closer
		me.global_position = middle - gap
		other.global_position = middle + gap
		me.dance(main.clock.beat, ["Groove"])
		other.dance(main.clock.beat, ["Spin steps" if turn > 0.0 and turn < 1.0 else "Groove"], 1.0)
		var high: Vector3 = other.global_position + Vector3(0, other.height() * 1.05, 0) - apart.normalized() * 0.42
		var low: Vector3 = me.to_global(Vector3(-0.4, 1.7, me.global_position.distance_to(other.global_position) * 0.5))
		var at := low.lerp(high, raised)
		me.reach(me.to_local(at), "Right")
		other.reach(other.to_local(at), "Left")
		t += (await _tick) * Dance.TEMPO
	if is_instance_valid(other):
		other.rotation.y = from
		other.face(me.global_position)
	_let_go()

func _dance(_thing_: String, _line: String) -> void:
	await _fade(1.0)
	if not is_instance_valid(other):
		return
	_get_up()
	# close enough to take each other's hands
	var middle: Vector3 = (main.player.global_position + other.global_position) * 0.5
	middle = _dance_floor(middle)
	var from := _open_side(middle)
	var way := Vector3.UP.cross(from) # seen from the side
	main.player.global_position = middle - way * 0.68
	other.global_position = middle + way * 0.68
	main.player.face(other.global_position)
	other.face(main.player.global_position)
	_shot = []
	_side = (from + Vector3(0, 0.16, 0)).normalized()
	_cut = true
	_zoom = 1.05
	_fade(0.0)
	await _both(6.0, "Groove", 1.0)
	await _both(8.0, "Step touch", 2.0)
	await _twirl(4.0)
	if main.st.partner() == who.get("id", "-"):
		_hearts(4)
		await _both(10.0, "Slow sway", 2.0, true)
	else:
		await _both(8.0, "Hands up", 2.0)
	if is_instance_valid(other):
		main.player.act("Laugh")
		other.act("Laugh")
	await _for(0.8)
	await _fade(1.0)
	_zoom = 1.0
	if not is_instance_valid(other):
		return
	_let_go()
	_sit_down()
	_shot = stage.cam
	_cut = true
	await _for(0.2)
	await _fade(0.0)

## Side by side in front of a show, from behind the sofa and from the front in turn.
func _watch(_thing_: String, _line: String) -> void:
	_shot = stage.view
	_cut = true
	for p in [main.player, other]:
		p.watch(main.room.show.singer)
	await _for(4.2)
	_shot = stage.cam
	_cut = true
	var t := 0.0
	while t < 3.2 and not _skip:
		t += await _tick
		for p in [main.player, other]:
			if is_instance_valid(p) and t > 0.8:
				var gap := 0.05 + 0.13 * absf(sin(t * TAU + (0.4 if p == other else 0.0)))
				for side in ["Left", "Right"]:
					p.reach(Vector3(gap if side == "Left" else -gap, p.height() * 0.62, 0.48) + p.drop(), side)
	_let_go()
	if is_instance_valid(other):
		_begin_watching()

func _goodnight(_thing_: String, _line: String) -> void:
	await _fade(1.0)
	if not is_instance_valid(other):
		return
	_get_up()
	main.player.face(other.global_position)
	other.face(main.player.global_position)
	_shot = []
	_side = Vector3.ZERO
	_cut = true
	await _for(0.3)
	await _fade(0.0)
	if main.st.partner() == who.id:
		await _kiss("", Romance.SAYS[who.id].sweet)
	elif main.st.friend(who.id):
		await _hug("", "")
	else:
		await _shake()

# ---------- romance ----------
func _flirt(_thing_: String, line: String) -> void:
	_say("", Romance.OPENERS.pick_random())
	main.player.act("Talk with gestures")
	await _for(2.2)
	main.player.act("")
	_say(_name(), line)
	other.act("Laugh")
	_hearts(3)
	await _for(maxf(2.2, line.length() * 0.055))

## Hands on the table, or between the two when they stand.
func _hands(_thing_: String, line: String) -> void:
	if main.player.seated:
		_meet_hands(1.32, 0.1, 0.05)
	else:
		_approach(1.25)
		await _until_there()
		if not is_instance_valid(other):
			return
		await _beside(1.25)
		if not is_instance_valid(other):
			return
		var gap: float = main.player.global_position.distance_to(other.global_position)
		for p in [main.player, other]:
			for side in ["Left", "Right"]:
				p.reach(Vector3(0.2 if side == "Left" else -0.2, p.height() * 0.45, gap * 0.5), side)
	await _for(0.8)
	_say(_name(), line)
	_hearts(4)
	await _for(maxf(2.6, line.length() * 0.055))
	_let_go()

func _let_go() -> void:
	for p in [main.player, other]:
		if is_instance_valid(p):
			for side in ["Left", "Right"]:
				p.reach(null, side)

func _askout(_thing_: String, line: String) -> void:
	_say("", "You ask %s to be your partner. The rain holds its breath." % _name())
	main.player.act("Talk")
	await _for(1.8)
	main.player.act("")
	await _hands("", line)
	if main.player.seated:
		await _kiss("", "")
	else:
		await _hug("", "")

## Arms round each other. The one who is taller goes over the shoulders.
func _hug(_thing_: String, _line: String) -> void:
	if main.player.seated:
		return
	_zoom = 0.7
	await _close(0.62)
	if not is_instance_valid(other):
		return
	var me_tall: bool = main.player.height() >= other.height()
	for p in [main.player, other]:
		var over: bool = (p == main.player) == me_tall
		p.watch(null)
		p.reach(Vector3(-0.2, p.height() * (0.72 if over else 0.58), 0.8), "Right")
		p.reach(Vector3(0.22, p.height() * (0.66 if over else 0.52), 0.8), "Left")
	_hearts(3 if main.st.partner() == who.get("id", "-") else 0)
	await _for(2.4)
	_let_go()
	_zoom = 1.0
	await _for(0.3)
	await _apart()

func _kiss(_thing_: String, line: String) -> void:
	if line:
		_say(_name(), line)
		await _for(maxf(1.6, line.length() * 0.05))
		_say("", "")
	var me: Node3D = main.player
	var sat: bool = me.seated
	_zoom = 0.6
	if sat: # slide together on the bench
		await _slide([0.24, -0.24], [0.4, -0.4], 0.7)
		_meet_hands(1.35, 0.1, 0.05)
	else:
		await _close(0.72)
		if is_instance_valid(other):
			for p in [me, other]:
				p.reach(Vector3(-0.2, p.height() * 0.55, 0.6), "Right")
				p.reach(Vector3(0.2, p.height() * 0.5, 0.6), "Left")
	await _lean(1.0, 0.7)
	_hearts(6)
	await _for(1.3)
	await _lean(0.0, 0.6)
	_zoom = 1.0
	_let_go()
	if sat:
		await _slide([-0.24, 0.24], [-0.4, 0.4], 0.5)
	else:
		await _apart()

## Closer than _approach goes: the last step, standing still at the end.
func _close(gap: float) -> void:
	_approach(1.5)
	await _until_there()
	if is_instance_valid(other):
		await _beside(1.5)
	if not is_instance_valid(other):
		return
	var a: Vector3 = main.player.global_position
	var b: Vector3 = other.global_position
	var way := Vector3(b.x - a.x, 0, b.z - a.z)
	var step := (way.length() - gap) * 0.5
	way = way.normalized()
	main.player.go(a + way * step)
	other.go(b - way * step)
	await _until_there()
	await _for(0.25)

func _apart() -> void:
	if not is_instance_valid(other):
		return
	var a: Vector3 = main.player.global_position
	var b: Vector3 = other.global_position
	var way := Vector3(b.x - a.x, 0, b.z - a.z).normalized() * 0.45
	for i in 2:
		var p: Node3D = [main.player, other][i]
		var to: Vector3 = p.global_position + way * (1.0 if i else -1.0)
		if not main.blocked_for(p, to):
			p.go(to)
	_begin_watching()
	await _until_there()

const SEAT_BACK := 0.9

## Moves and turns both by hand, for sitting people. Skipping puts them where they would end up.
func _slide(by: Array, turn: Array, seconds: float) -> void:
	var people := [main.player, other]
	var from := people.map(func(p): return p.global_transform)
	var t := 0.0
	while t < 1.0:
		t = 1.0 if _skip else minf(1.0, t + (await _tick) / seconds)
		for i in 2:
			if is_instance_valid(people[i]):
				var k := smoothstep(0.0, 1.0, t)
				# turning on the seat, which is behind the feet
				var seat: Vector3 = from[i] * Vector3(0, 0, -SEAT_BACK) + stage.along * by[i] * k
				var way: Basis = from[i].basis.rotated(Vector3.UP, turn[i] * k)
				people[i].global_transform = Transform3D(way, seat + way * Vector3(0, 0, SEAT_BACK))

## Brings two faces together until the lips meet, or back to upright with 0.
func _lean(to: float, seconds: float) -> void:
	if to > 0.0: # measured while both still stand straight
		_lips = (main.player.bone("Head") + other.bone("Head")) * 0.5 + Vector3(0, 0.05, 0)
	var t := 0.0
	while t < 1.0:
		t = 1.0 if _skip else minf(1.0, t + (await _tick) / seconds)
		var k := smoothstep(0.0, 1.0, t)
		for p in [main.player, other]:
			if is_instance_valid(p):
				p.lean(_lips, k if to > 0.0 else 1.0 - k)

var _lips := Vector3.ZERO

## A few hearts of neon that drift up from between the two.
func _hearts(n: int) -> void:
	var made := []
	var from: Vector3 = (main.player.eyes() + other.eyes()) * 0.5 + Vector3(0, 0.15, 0)
	for i in n:
		var h := M.add(main, _heart(), M.neon(Color("ff2a78"), 1.0), from, false)
		h.scale = Vector3.ONE * 0.001
		made.append(h)
	var t := 0.0
	while t < 2.4 and n > 0 and not _skip:
		t += await _tick
		var cam: Camera3D = main.cam
		for i in n:
			var u := clampf((t - i * 0.18) / 1.5, 0.0, 1.0)
			made[i].global_position = from + cam.global_basis.x * sin(i * 2.4 + u * 3.0) * (0.12 + 0.2 * u) + Vector3(0, u * 0.95, 0)
			made[i].global_basis = cam.global_basis.scaled(Vector3.ONE * maxf(0.001, sin(u * PI) * (0.8 + 0.4 * (i % 2))))
	for h in made:
		if is_instance_valid(h):
			h.queue_free()

static var _heart_mesh: Mesh

static func _heart() -> Mesh:
	if _heart_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.BACK)
		for i in 32:
			for v in [Vector2.ZERO, _heart_at(i), _heart_at(i + 1)]:
				st.add_vertex(Vector3(v.x, v.y, 0) * 0.0065)
		_heart_mesh = st.commit()
	return _heart_mesh

static func _heart_at(i: int) -> Vector2:
	var a := TAU * i / 32.0
	return Vector2(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))

## A walk hand in hand: _hang for two who are together.
func _stroll(_thing_: String, line: String) -> void:
	await _hang("", "")
	if is_instance_valid(other):
		main.player.act("")
		other.act("")
		await _kiss("", line)

func _part_ways(_thing_: String, line: String) -> void:
	main.player.act("Talk")
	await _for(1.8)
	main.player.act("")
	_say(_name(), line)
	other.act("Talk")
	await _for(maxf(2.2, line.length() * 0.055))
	await _shake()

## The player takes a chair, watches the stage while time passes, and claps at the end.
func _show(_thing_: String, _line: String) -> void:
	var me: Node3D = main.player
	var from := me.global_transform
	var seat := stage
	var sitting: Transform3D = main.room.sitting(seat)
	var up := Transform3D(sitting.basis, Vector3(sitting.origin.x, from.origin.y, sitting.origin.z))
	me.watch(null)
	me.face(null)
	await _fade(1.0) # past the table without climbing over it
	me.global_transform = up
	_cut = true
	_shot = [seat.at * seat.cam[0], seat.at * seat.cam[1]]
	await _fade(0.0)
	me.act("Sit down (chair)", 1.5)
	await _glide(up, sitting, 1.25)
	me.act("Sit idle (chair)", 0.9)
	var now: float = main.st.s.min
	var stage_: Vector3 = main.room.show.global_position
	var t := 0.0
	var cut := 0
	while t < 11.0 and not _skip:
		t += await _tick
		_say("", _hour(now + 45.0 * smoothstep(0.1, 0.95, t / 11.0)))
		if cut == 0 and t > 3.6: # the whole stage from the middle of the room
			cut = 1
			_cut = true
			_shot = [stage_ + Vector3(0.6, 2.5, 7.2), stage_ + Vector3(0, 1.5, 0)]
		elif cut == 1 and t > 8.4:
			cut = 2
			_cut = true
			_shot = [seat.at * seat.cam[0], seat.at * seat.cam[1]]
		if cut == 1:
			_shot[0] = stage_ + Vector3(0.6 - (t - 3.6) * 0.45, 2.5, 7.2)
		if t > 9.0:
			var gap := 0.05 + 0.13 * absf(sin(t * TAU))
			for side in ["Left", "Right"]:
				me.reach(Vector3(gap if side == "Left" else -gap, me.height() * 0.62, 0.48), side)
	_say("", "")
	for side in ["Left", "Right"]:
		me.reach(null, side)
	me.act("Stand up (chair)", 1.3)
	await _glide(sitting, up, 1.1)
	await _fade(1.0)
	me.act("")
	me.global_transform = from
	_shot = []
	_cut = true
	await _fade(0.0)

## A card held up at the edge of the stage, and a bow in return.
func _tip(thing: String, _line: String) -> void:
	var me: Node3D = main.player
	_shot = [stage.cam[0], stage.cam[1]]
	me.go(stage.at.origin)
	me.face(stage.at.origin + stage.at.basis.z * 5.0)
	await _until_there()
	me.hold(_thing(thing))
	me.reach(Vector3(-0.2, me.height() * 0.8, 0.95))
	await _for(1.1)
	main.room.show.thank()
	await _for(0.5)
	_drop(me)
	me.reach(null)
	await _for(0.5)
	me.act("Clap")
	await _for(1.6)
	me.act("")
	_shot = []

# ---------- The Last Order ----------
## The golden ladle: handed over by the deacon, or taken from the pulpit.
func _ordain(thing: String, line: String) -> void:
	var me: Node3D = main.player
	if other:
		_say("", "It is yours, if you can stand the smell of broth.")
		await _pass(other, me, _thing(thing))
	else:
		await _at_pulpit()
		me.act("Use _ press", 1.2)
		await _for(0.8)
		me.act("")
		me.hold(_thing(thing))
	_say("", line)
	me.reach(Vector3(-0.42, me.height() * 0.86, 0.42))
	await _for(1.2)
	if other:
		other.act("Bow")
	if main.room:
		main.room.cheer = true
	await _for(2.0)
	await _hall_quiet()

## Behind the pulpit, seen from the benches.
func _at_pulpit() -> void:
	var me: Node3D = main.player
	me.watch(null)
	me.go(stage.at.origin)
	me.face(stage.at.origin + stage.at.basis.z * 5.0)
	_shot = [stage.cam[0], stage.cam[1]]
	await _until_there()

func _hall_quiet() -> void:
	if main.room:
		main.room.cheer = false
	_say("", "")
	_drop(main.player)
	main.player.reach(null)
	main.player.act("")
	await _for(0.3)
	if other == null:
		_shot = []

## The opening of a sermon: a word, the ladle goes up, and the hall answers.
func _sermon(thing: String, _line: String) -> void:
	var me: Node3D = main.player
	await _at_pulpit()
	me.hold(_thing(thing))
	me.act("Talk with gestures")
	_say("You", ["It is raining. It was raining then, too. And still it served.", "Who here has had a warm bowl today?", "They told you it is broken. It is resting."].pick_random())
	await _for(3.0)
	if stage: # over the shoulder, to the benches
		_cut = true
		_shot = [stage.hall[0], stage.hall[1]]
	me.act("")
	me.reach(Vector3(-0.42, me.height() * 0.95, 0.35))
	_say("", "Bowls up!")
	if main.room:
		main.room.cheer = true
	await _for(2.4)
	await _hall_quiet()

## A walk through the market, with the deacon, and back.
func _seek(_thing_: String, line: String) -> void:
	_say(_name(), line)
	other.act("Point")
	await _for(1.3)
	main.player.act("Thumbs up")
	await _for(1.0)
	await _fade(1.0)
	_say("", "An hour in the market")
	await _for(1.1)
	_say("", "")
	main.player.act("")
	await _fade(0.0)
	await _shake()

## The first bowl of many.
func _feast(thing: String, line: String) -> void:
	_say("", line)
	await _serve(thing, false)
	await _for(0.5)
	if main.room:
		main.room.cheer = true
	other.act("Bow")
	await _for(1.6)
	await _hall_quiet()

## Winning somebody over: a bowl, a joke or an ear. `thing` ends in + when it is what they were waiting for.
func _pitch(thing: String, line: String) -> void:
	var me: Node3D = main.player
	var won := thing.ends_with("+")
	match thing.trim_suffix("+"):
		"bowl":
			_say("You", "On the house. Careful, it is hot.")
			await _pass(me, other, _thing("bowl"))
			if not is_instance_valid(other):
				return
			_say("", "")
			var bowl: Node3D = other.hold(null)
			if bowl and is_instance_valid(bowl):
				await _slurp(other, bowl, 2)
				if is_instance_valid(other):
					_put_away(other, "Left")
		"joke":
			_say("You", "So this dishwasher rolls into a noodle bar ...")
			me.act("Talk with gestures")
			await _for(2.6)
			_say("You", "... and the cook says: we do not serve your kind. We rinse them!")
			await _for(2.2)
			me.act("")
			if won and is_instance_valid(other):
				other.act("Laugh")
				await _for(1.6)
		_:
			_say("", "You say nothing, and mean it.")
			other.act("Talk with gestures")
			for k in 3:
				me.nod(0.16)
				await _for(0.7)
				me.nod(0.0)
				await _for(0.6)
	if not is_instance_valid(other):
		return
	other.watch(me)
	_say(_name(), line)
	other.act("Thumbs up" if won else "Talk with gestures")
	await _for(maxf(2.2, line.length() * 0.05))
	if is_instance_valid(other):
		other.act("")
	_say("", "")
	if won:
		await _shake()

## An hour of practice with a member, at what they are good at.
func _drill(thing: String, _line: String) -> void:
	var me: Node3D = main.player
	match thing:
		"voice":
			_say("", "Louder. As if the soup were on fire.")
			for p in [me, other, me]:
				if is_instance_valid(p):
					p.act("Talk with gestures")
					await _for(1.4)
				if is_instance_valid(p):
					p.act("")
		"legs":
			_say("", "Quick feet! Mind the bowls!")
			me.act("Clap")
			var t := 0.0
			while t < 3.6 and not _skip and is_instance_valid(other):
				other.dance(t * 2.4, ["Spin steps"])
				t += await _tick
		"hands":
			_say("", "Fold the slip. Turn it. That is a hat.")
			for k in 2:
				for p in [me, other]:
					if is_instance_valid(p):
						p.act("Use _ press", 1.3)
				await _for(1.5)
		_:
			_say("", "First one to blink does the dishes.")
			_zoom = 0.6
			await _for(3.4)
			_zoom = 1.0
			me.act("Laugh")
	if is_instance_valid(other):
		me.act("Laugh" if thing == "nerve" else "Thumbs up")
		other.act("Laugh")
	await _for(1.4)

## Stirring the big pot, and the first bowl out of it.
func _stir(thing: String, _line: String) -> void:
	var me: Node3D = main.player
	me.go(stage.stand)
	_face_stage()
	await _until_there()
	_film_me(0.9, 4.2, 3.0, 1.9)
	me.hold(_thing(thing))
	var t := 0.0
	while t < 4.0 and not _skip and stage:
		var over: Vector3 = stage.pot + Vector3(sin(t * 3.0), 0, cos(t * 3.0)) * 0.3 + Vector3(0, 0.75, 0.75)
		me.reach(_reached(over))
		t += await _tick
	_say("", "Bowls up!")
	_drop(me)
	await _slurp(me, _thing("bowl"), 2)
	_put_away(me, "Left")
	_say("", "")
	_shot = []

## A place in the world as somebody who faces the stage would reach for it.
func _reached(spot: Vector3) -> Vector3:
	return main.player.global_transform.orthonormalized().affine_inverse() * spot

## An order slip is stamped and goes up on the rail.
func _dispatch(thing: String, line: String) -> void:
	var me: Node3D = main.player
	me.go(stage.stand)
	_face_stage()
	await _until_there()
	_film_me(0.8, 4.0, 2.8, 1.8)
	me.hold(_thing(thing))
	me.reach(_front(me, 0.75, 0.6))
	await _for(0.9)
	main.audio.beep(196, 0.08)
	me.reach(null)
	_drop(me)
	me.act("Point")
	_say("You", line)
	main.audio.beep(1175, 0.3)
	await _for(2.0)
	_say("", "")
	_shot = []

## A bowl from the little Machine.
func _blessed(thing: String, _line: String) -> void:
	var me: Node3D = main.player
	me.go(stage.stand)
	_face_stage()
	await _until_there()
	me.act("Bow")
	await _for(1.4)
	me.act("")
	main.audio.beep(1320, 0.4)
	_say("", "Ding.")
	await _for(0.9)
	_say("", "")
	_film_me(0.8, 3.4, 2.3, 1.8)
	await _slurp(me, _thing(thing), 3)
	_put_away(me, "Left")
	_shot = []

func _hour(mins: float) -> String:
	return "%02d:%02d" % [int(mins / 60.0) % 24, int(mins) % 60]

## Moves the player along by hand, for sitting and lying where walking does not go.
func _glide(a: Transform3D, b: Transform3D, seconds: float) -> void:
	var t := 0.0
	while t < 1.0 and not _skip:
		t = minf(1.0, t + (await _tick) / seconds)
		main.player.global_transform = a.interpolate_with(b, smoothstep(0.0, 1.0, t))
	main.player.global_transform = b

## At the wardrobe: reach in, turn round, and a ring of light changes the clothes on the way up.
func _wear(thing: String, _line: String) -> void:
	var me: Node3D = main.player
	var next := State.dressed(main.st.s, thing)
	Person.fetch(State.model(next))
	var inward: Vector3 = stage.at.origin
	me.go(stage.stand)
	me.face(inward)
	await _until_there()
	await _for(0.35)
	me.act("Use _ press", 1.3)
	await _for(0.9)
	me.act("")
	pose()
	await _for(0.45)
	var tall: float = me.height()
	var ring := M.add(main, M.torus(0.62, 0.68), M.neon(Color("35f2e0"), 4.0), Vector3.ZERO, false)
	var glow := OmniLight3D.new()
	glow.light_color = Color("35f2e0")
	glow.omni_range = 3.5
	ring.add_child(glow)
	var changed := false
	var t := 0.0
	while t < 2.0 and not _skip:
		var up := smoothstep(0.0, 1.0, t if t < 1.0 else 2.0 - t)
		ring.global_position = me.global_position + Vector3(0, 0.05 + up * tall, 0)
		glow.light_energy = 1.0 + 7.0 * maxf(0.0, 1.0 - absf(t - 1.0) * 5.0)
		if t >= 1.0 and not changed:
			while not Person.fetched(State.model(next)) and not _skip:
				await _tick
			changed = true
			main.wear(thing)
			main.audio.beep(880, 0.18)
		t += (await _tick) * 1.5
	ring.queue_free()
	if not changed:
		main.wear(thing)
	me.act("Look around" if not thing.get_slice(":", 0) in ["jk", "lc", "hc"] else "Thumbs up", 1.4)
	await _for(1.5)

## Stands in front of the wardrobe, facing the room.
func pose() -> void:
	main.player.go(stage.stand)
	main.player.face(stage.stand + stage.at.basis.z * 5.0 + stage.at.basis.x * 0.9 * stage.get("lean", 1.0))

# ---------- camera ----------
## Blends the follow camera into a view of both people from the side, and back.
func shoot(cam: Camera3D, dt: float) -> void:
	var on: bool = (stage or is_instance_valid(other)) and (active or main.ui.sheet_open())
	if on and _alone():
		_shoot_alone(cam, dt)
		return
	on = on and is_instance_valid(other)
	_mix = move_toward(_mix, 1.0 if on else 0.0, dt * 1.8)
	if not on:
		if _mix > 0.0 and _last:
			_blend(cam, _last[0], _last[1])
		else:
			_side = Vector3.ZERO
		return
	var a: Vector3 = main.player.global_position
	var b: Vector3 = other.global_position
	var middle := (a + b) * 0.5 + Vector3(0, 1.95 + (1.0 - _zoom) * 0.7, 0)
	var line := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	if _side == Vector3.ZERO:
		# stay on the side the camera is on already, unless something is in the way there
		var best := -INF
		for turn in [1.0, 0.75, 1.25, -1.0, -0.75, -1.25]:
			var way := line.rotated(Vector3.UP, turn * PI * 0.5)
			way.y = 0.16
			way = way.normalized()
			var score: float = minf(main.clear_view(middle, way, 4.4), 4.4) + way.dot((cam.position - middle).normalized()) * 0.8 - absf(absf(turn) - 1.0)
			if score > best:
				best = score
				_side = way
	var spot: Vector3 = middle + _side * main.clear_view(middle, _side, 4.4 * _zoom)
	if main.ui.sheet_open():
		# the menu stands on the right, so the people move to the left
		middle += Vector3.UP.cross(_side).normalized() * 1.5
		spot += Vector3.UP.cross(_side).normalized() * 1.5
	if _last and not _cut:
		var k := 1.0 - exp(-dt * 7.0)
		spot = _last[0].lerp(spot, k)
		middle = _last[1].lerp(middle, k)
	_cut = false
	_last = [spot, middle]
	_blend(cam, spot, middle)

## Whether the camera is on the player alone.
func _alone() -> bool:
	return not _shot.is_empty() or stage.get("kind", "") in ["wardrobe", "table"]

func _shoot_alone(cam: Camera3D, dt: float) -> void:
	_mix = move_toward(_mix, 1.0, dt * 1.8)
	var spot: Vector3
	var at: Vector3
	if _shot:
		spot = _shot[0]
		at = _shot[1]
		at.y += (1.0 - _zoom) * 0.6
		spot = at + (spot - at) * _zoom
		if main.ui.sheet_open(): # the menu stands on the right
			var aside: Vector3 = (at - spot).cross(Vector3.UP).normalized() * 1.2
			spot += aside
			at += aside
	elif stage.kind == "table": # down on the table, over the player's hands
		var table: Node3D = main.room.tables[stage.table].node
		spot = table.to_global(table.cam[0])
		at = table.to_global(table.cam[1])
		var beside: Vector3 = table.global_basis.x * spot.distance_to(at) * 0.42
		spot += beside
		at += beside
	else: # the wardrobe behind the player, from out in the room
		var out: Vector3 = stage.at.basis.z
		at = stage.stand + Vector3(0, 1.6, 0)
		var way: Vector3 = (out + stage.at.basis.x * 0.35 * stage.get("lean", 1.0) + Vector3(0, 0.14, 0)).normalized()
		spot = at + way * main.clear_view(at, way, 4.3)
		if main.ui.sheet_open(): # the menu stands on the right
			at += Vector3.UP.cross(way).normalized() * 1.3
			spot += Vector3.UP.cross(way).normalized() * 1.3
	if _last and not _cut:
		var k := 1.0 - exp(-dt * 7.0)
		spot = _last[0].lerp(spot, k)
		at = _last[1].lerp(at, k)
	_cut = false
	_last = [spot, at]
	_blend(cam, spot, at)

## True for one frame when the camera jumps instead of gliding.
var _cut := false
## Below 1 the camera comes closer.
var _zoom := 1.0
var _last := []

func _blend(cam: Camera3D, spot: Vector3, at: Vector3) -> void:
	var w := smoothstep(0.0, 1.0, _mix)
	var ahead := cam.position - cam.basis.z * 5.0
	cam.position = cam.position.lerp(spot, w)
	cam.look_at(ahead.lerp(at, w))
	if w > 0.5:
		main.player.visible = true
	if _mix <= 0.0:
		_last = []
