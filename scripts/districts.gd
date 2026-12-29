extends RefCounted
## The seven districts around the core: where they are, how they look, and what stands on their special blocks.
## city.gd builds the core and lends its building functions; this file sets the style and adds the landmarks.

const M = preload("res://scripts/mesh_lib.gd")
const Kit = preload("res://scripts/city_kit.gd")
const WATER = preload("res://shaders/water.gdshader")

## Blocks run from -HALF to HALF on both axes; the core is the middle five by five.
const HALF := 4
const CORE := 2
## How far from the middle a person can walk.
const EDGE := 184.0
## One letter per block, west to east, rows from north to south.
const MAP := [
	"LLHHHHHGG",
	"LLLHHHHGG",
	"LLCCCCCGG",
	"RRCCCCCGS",
	"RRCCCCCSS",
	"RRCCCCCSS",
	"KRCCCCCSS",
	"KKKKQQQQS",
	"KKKKQQQQQ",
]
## n name, c colour on the map, haze colour of the air, thick how much of it, metro where its station is,
## sight the spot with something to do, and for the builder: shapes, rooms, neon, walls, tall, lit, tidy, lamp, paving, signs, spans.
const LIST := {
	"C": {"n": "CHROMESIDE PLAZA", "c": "4a3f9a", "haze": "8d7bff", "thick": 0.0, "metro": Vector2(0, -12.4), "sound": ""},
	"R": {"n": "RED LIGHT", "c": "d0285a", "haze": "ff2f5e", "thick": 0.5, "metro": Vector2(-131, 7.5), "sight": Vector2(-120, 9.6), "sound": "",
		"shapes": ["octagon", "crammed", "slab", "twins", "crammed", "octagon"], "rooms": ["lounge", "bar", "hotel", "karaoke", "arcade", "lounge", "hotel"],
		"neon": ["ff2f5e", "ff4aa0", "ff3038", "c83cff"], "walls": ["5a2a36", "4a2438", "62303a", "3c2434", "6a3a3c", "482a40"], "tall": 0.72, "lit": 1.5,
		"lamp": ["ff3a5a", "ff4a90"], "paving": "3a262e", "signs": ["BAR", "ROUGE", "HOTEL", "LOUNGE", "CLUB", "DANCE", "MOON", "VELVET", "SING"], "spans": 5, "lanterns": 0.75},
	"K": {"n": "THE SLUMS", "c": "8a6a3a", "haze": "9a7a4a", "thick": 0.45, "metro": Vector2(-107.6, 132), "sight": Vector2(-160, 128), "sound": "wind",
		"shapes": ["crammed", "pods", "crammed", "decks"], "rooms": ["shack", "flat", "pawn", "store", "capsules", "workshop", "bar"],
		"neon": ["ff9a3a", "c8603a", "5fae9a", "d0a040"], "walls": ["6a5644", "5a4c40", "74604a", "4e463e", "66543c", "5c4a42"], "tall": 0.74, "lit": 0.6,
		"lamp": ["ff8a30", ""], "paving": "332e28", "signs": ["PAWN", "LOANS", "REPO", "BLOOD", "SCRAP", "WATER", "BEDS"], "spans": 7, "lanterns": 0.12},
	"L": {"n": "LANTERN QUARTER", "c": "c8862a", "haze": "ff9a4a", "thick": 0.35, "metro": Vector2(-110, -113), "sight": Vector2(-160, -70.6), "sound": "",
		"shapes": ["temple", "crammed", "temple", "octagon", "slab"], "rooms": ["shrine", "store", "pharmacy", "bar", "flat", "laundry"],
		"neon": ["ff8a2a", "ffc04d", "ff4a2a", "3fc0a0"], "walls": ["7a4a34", "6a3a30", "84604a", "5c4438", "8a6a4a", "704038"], "tall": 0.85, "lit": 1.25,
		"lamp": ["ff9238", "ffb050"], "paving": "4a362e", "signs": ["TEA", "INCENSE", "HERBS", "DUMPLING", "SILK", "TATTOO", "NOODLE"], "spans": 6, "lanterns": 0.9},
	"H": {"n": "HELIX HEIGHTS", "c": "7fb8e0", "haze": "a8d4ff", "thick": 0.3, "metro": Vector2(-9, -110.5), "sight": Vector2(0, -113), "sound": "",
		"shapes": ["glass", "flared", "glass", "octagon", "twins"], "rooms": ["lobby", "servers", "lobby", "pharmacy", "servers"],
		"neon": ["7fd4ff", "e8f6ff", "a0c8ff", "60ffe0"], "walls": ["a8b0ba", "98a2ae", "b4bac2", "8e98a4", "a0aab8", "bcc2c8"], "tall": 1.35, "lit": 1.3, "tidy": true,
		"lamp": ["d8ecff"], "paving": "62666e", "signs": ["HELIX", "ZENTEK", "ORBIS"], "spans": 0, "lanterns": 0.0},
	"G": {"n": "GREENBELT", "c": "4aa85a", "haze": "7fe08a", "thick": 0.35, "metro": Vector2(130.6, -70), "sight": Vector2(120, -67.4), "sound": "wind",
		"shapes": ["farm", "silos", "farm", "works"], "rooms": ["farm", "store", "farm", "workshop", "flat"],
		"neon": ["ff4ac8", "7fff8a", "c06aff", "5fe0a0"], "walls": ["6a7a6a", "5c6e62", "78826c", "566a60", "7c8a78", "62705e"], "tall": 0.9, "lit": 1.0,
		"lamp": ["c8ffc0", "ff9ae0"], "paving": "3a443a", "signs": ["GREENS", "SEEDS", "HYDRO", "WATER"], "spans": 1, "lanterns": 0.0},
	"S": {"n": "THE SMELTER", "c": "c8501e", "haze": "ff6a20", "thick": 0.6, "metro": Vector2(130, 49), "sight": Vector2(116.4, 48), "sound": "works", "ash": true,
		"shapes": ["works", "silos", "decks", "works", "silos"], "rooms": ["workshop", "warehouse", "bar", "warehouse", "workshop", "capsules"],
		"neon": ["ff6a1e", "ff9a2a", "ff4020", "ffb84a"], "walls": ["54443c", "4a403c", "5e4a3c", "443e3e", "664c38", "4c4644"], "tall": 1.0, "lit": 0.7,
		"lamp": ["ff7a28"], "paving": "2c2826", "signs": ["SCRAP", "STEEL", "UNION", "GAS", "TOOLS"], "spans": 2, "lanterns": 0.0},
	"Q": {"n": "THE DOCKS", "c": "2f86a0", "haze": "5fa8b8", "thick": 0.7, "metro": Vector2(51, 129.6), "sight": Vector2(60, 181.6), "sound": "waves",
		"shapes": ["works", "slab", "works", "crammed"], "rooms": ["warehouse", "bar", "store", "warehouse", "pawn", "capsules"],
		"neon": ["35c8e0", "ffb04a", "5fe8d0", "ff5a4a"], "walls": ["4a6068", "5c5650", "3e545e", "6a5a4c", "505c60", "5a4a48"], "tall": 0.72, "lit": 0.8,
		"lamp": ["ffb060", "8fe0ff"], "paving": "3a3e40", "signs": ["FISH", "ROPE", "CREW", "DIVE", "FREIGHT", "BAIT"], "spans": 2, "lanterns": 0.1},
}
## Streets that were built over: 29 of the 144 stretches between two blocks. x and y are the block, z says which
## half has a building on it: 0 both, -1 the north or west half, 1 the south or east half. The other half is a
## yard, kept open for the doors on it. EAST: the street east of the block; SOUTH: the one south of it.
const SHUT_EAST := [
	Vector3i(-4, 4, 0), Vector3i(-3, 2, -1), Vector3i(-2, -2, 0), Vector3i(-2, 2, -1), Vector3i(-1, -1, 0), Vector3i(-1, 1, 1),
	Vector3i(0, -2, 0), Vector3i(1, -3, 1), Vector3i(1, 4, 1), Vector3i(2, -4, 0), Vector3i(2, 4, 0), Vector3i(3, -1, 0),
	Vector3i(3, 4, -1),
]
const SHUT_SOUTH := [
	Vector3i(-4, -3, 0), Vector3i(-4, 2, -1), Vector3i(-3, -4, 0), Vector3i(-3, -1, 0), Vector3i(-2, 0, 1), Vector3i(0, -4, 1),
	Vector3i(0, 2, 0), Vector3i(0, 3, -1), Vector3i(1, -1, -1), Vector3i(1, 0, -1), Vector3i(2, -2, 1), Vector3i(2, 1, 0),
	Vector3i(2, 2, 0), Vector3i(3, -3, 1), Vector3i(4, -4, 1), Vector3i(4, 2, -1),
]
const SIGNS := {
	"lounge": ["ROUGE", "SCARLET", "MOONLIGHT"], "hotel": ["HOTEL HEART", "HOTEL AMOUR", "HOTEL LUNA"], "karaoke": ["KARAOKE", "SING SING"], "shack": ["NO. 14", "NO. 9B", "NO. 31"],
}

## Blocks where a venue stands instead of the houses of build 15, and where the dice stood after those houses: see DICE in city.gd.
const TAKEN := {
	Vector2i(-2, -3): 7184849985652683823, Vector2i(-1, -3): 4528344667206310552, Vector2i(3, -1): 5808543151895252781, Vector2i(-3, 1): 9027641621927343117,
	Vector2i(3, 2): 4780900015019819991, Vector2i(-2, 3): 8060173588456313519, Vector2i(2, 3): -9165561944471006815, Vector2i(0, 4): -4795756368494338530,
}

var city
var kit: Kit
var _rng: RandomNumberGenerator

func _init(of) -> void:
	city = of
	kit = of.kit
	_rng = of._rng

# ---------- where things are ----------
static func letter(i: int, j: int) -> String:
	return MAP[clampi(j, -HALF, HALF) + HALF][clampi(i, -HALF, HALF) + HALF]

static func of(p: Vector3) -> String:
	return letter(roundi(p.x / 40.0), roundi(p.z / 40.0))

## Where the player stands to use the metro.
static func metro(id: String) -> Vector3:
	var m: Vector2 = LIST[id].metro
	return Vector3(m.x, 0, m.y + 2.7)

static func sight(id: String) -> Vector3:
	var s: Vector2 = LIST[id].sight
	return Vector3(s.x, 0, s.y)

## Which sides of a block have no street any more: east, south, west, north, 1 for each.
static func closed(i: int, j: int) -> Vector4:
	var east := func(a: int, b: int) -> float: return 1.0 if SHUT_EAST.any(func(s): return s.x == a and s.y == b) else 0.0
	var south := func(a: int, b: int) -> float: return 1.0 if SHUT_SOUTH.any(func(s): return s.x == a and s.y == b) else 0.0
	return Vector4(east.call(i, j), south.call(i, j), east.call(i - 1, j), south.call(i, j - 1))

## Whether a point lies on a stretch of street that was built over.
static func shut(x: float, z: float) -> bool:
	var i := roundi(x / 40.0)
	var j := roundi(z / 40.0)
	var a := floori(x / 40.0)
	var b := floori(z / 40.0)
	if absf(z - j * 40.0) < 15.5 and absf(x - a * 40.0 - 20.0) < 4.6:
		return SHUT_EAST.any(func(s): return s.x == a and s.y == j)
	if absf(x - i * 40.0) < 15.5 and absf(z - b * 40.0 - 20.0) < 4.6:
		return SHUT_SOUTH.any(func(s): return s.x == i and s.y == b)
	return false

# ---------- building ----------
func build() -> void:
	var special := {
		Vector2i(-3, 0): _rouge_court, Vector2i(-3, 3): _shacks, Vector2i(-2, 4): _shacks, Vector2i(-4, 3): _court, Vector2i(-4, 4): _ruin,
		Vector2i(-3, -3): _market, Vector2i(-4, -2): _statue, Vector2i(0, -3): _garden, Vector2i(3, -2): _dome, Vector2i(4, -3): _glasshouses,
		Vector2i(3, 1): _furnace, Vector2i(4, 0): _tanks, Vector2i(1, 3): _yard, Vector2i(1, 4): _crane, Vector2i(3, 4): _crane,
	}
	var paving := {}
	for id in LIST:
		if id != "C":
			paving[id] = city._ground_mat(Color(LIST[id].paving), 1, 0)
	for j in range(-HALF, HALF + 1):
		for i in range(-HALF, HALF + 1):
			if maxi(absi(i), absi(j)) <= CORE:
				continue
			var id := letter(i, j)
			dress_as(id)
			_ground(i, j, paving[id])
			if TAKEN.has(Vector2i(i, j)):
				city.skip_block()
				_rng.state = TAKEN[Vector2i(i, j)]
			elif special.has(Vector2i(i, j)):
				special[Vector2i(i, j)].call(i, j)
			else:
				city._block(i, j)
	for id in LIST:
		dress_as(id)
		_station(id)
		if LIST[id].has("sight"):
			_mark(sight(id), Color(LIST[id].c))
	_streets()
	_gates()
	_edge()
	_harbour()
	for s in SHUT_EAST: # last, so that nothing built before changes
		_join(s, true)
	for s in SHUT_SOUTH:
		_join(s, false)
	dress_as("C")

## Hands the look of a district to the builders in city.gd.
func dress_as(id: String) -> void:
	var d: Dictionary = LIST[id]
	city.neon = d.neon.map(func(c): return Color(c)) if d.has("neon") else city.NEON
	city.walls = d.walls.map(func(c): return Color(c)) if d.has("walls") else city.WALLS
	city.tall = d.get("tall", 1.0)
	city.glow_up = d.get("lit", 1.0)
	city.tidy = d.get("tidy", false)
	city.shape_set = d.get("shapes", [])
	city.room_set = d.get("rooms", [])
	kit.signs = d.get("signs", Kit.SAD_SIGNS)

func _ground(i: int, j: int, paving: Material) -> void:
	var at := Vector3(i * 40, 0, j * 40)
	city.pave(i, j, paving)
	var tube := kit.glow(kit.pick(city.neon), 1.7)
	for side in 4:
		var f := Transform3D(Basis(Vector3.UP, side * PI / 2), at)
		for k in 6:
			if _rng.randf() < (0.85 if city.tidy else (0.5 if city.glow_up > 1.4 else 0.15)):
				kit.box(Vector3(3.4, 0.045, 0.05), tube, f.translated_local(Vector3((k - 2.5) * 3.75, 0.1, 15.72)), Kit.GLOW)

## Two buildings along the north side of a block, doors towards the open half.
## `rooms` can name what is behind a door, by which of the two buildings it is in.
func _back_row(i: int, j: int, rooms := {}) -> void:
	for n in 2:
		var o := Vector2(-7.5 + n * 15.0, -7.5)
		var t := {"x": i * 40.0 + o.x, "z": j * 40.0 + o.y, "w": 12.0, "d": 11.0, "o": o, "shape": city._next_shape(false), "id": "%d_%d_%d" % [i, j, n], "bare": false, "door_to": 0}
		if rooms.has(n):
			t.room = rooms[n]
		city._building(t)

func _solid(x: float, z: float, w: float, d: float, h: float) -> void:
	city.solids.append(AABB(Vector3(x - w * 0.5, 0, z - d * 0.5), Vector3(w, h, d)))

func _paint(c: String, rough := 0.5, metal := 0.0, rust := 0.1) -> Dictionary:
	return kit.worn(Color(c), rough, metal, rust)

## Ring on the ground where E does something.
func _mark(p: Vector3, c: Color) -> void:
	var tube := kit.glow(c.lerp(Color.WHITE, 0.2), 2.2)
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 0.6) / 20.0
		kit.bar(p + Vector3(cos(a) * 1.3, 0.26, sin(a) * 1.3), p + Vector3(cos(b) * 1.3, 0.26, sin(b) * 1.3), 0.045, tube, Kit.GLOW, 4)

## Entrance of a metro station: glass canopy over stairs, facing south.
func _station(id: String) -> void:
	var c := Color(LIST[id].c).lerp(Color.WHITE, 0.25)
	var m: Vector2 = LIST[id].metro
	var f := Kit.at(m.x, 0.2, m.y)
	kit.box(Vector3(5.0, 1.2, 0.25), kit.steel, f.translated_local(Vector3(0, 0.6, -1.4)), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.box(Vector3(0.25, 1.2, 3.0), kit.steel, f.translated_local(Vector3(s * 2.4, 0.6, 0)), Kit.STRUCTURE)
		kit.box(Vector3(0.06, 2.4, 2.8), kit.glass, f.translated_local(Vector3(s * 2.4, 2.4, 0)), Kit.STRUCTURE)
		for z in [-1.4, 1.4]:
			kit.bar(f * Vector3(s * 2.4, 0, z), f * Vector3(s * 2.4, 3.9, z), 0.09, kit.dark, Kit.STRUCTURE)
	kit.box(Vector3(5.6, 0.25, 3.8), kit.dark, f.translated_local(Vector3(0, 4.0, 0.2)), Kit.STRUCTURE)
	kit.box(Vector3(4.2, 0.06, 0.12), kit.glow(Color("fff0d8"), 4), f.translated_local(Vector3(0, 3.84, 0.4)), Kit.GLOW)
	kit.box(Vector3(4.6, 3.0, 0.1), kit.plastic, f.translated_local(Vector3(0, 1.6, -1.25)), Kit.STRUCTURE)
	for k in 6: # steps going down, seen from above
		kit.box(Vector3(4.4, 0.05, 0.4), kit.concrete if k % 2 else kit.dark, f.translated_local(Vector3(0, 0.36 - k * 0.05, 1.2 - k * 0.42)), Kit.STRUCTURE)
	kit.box(Vector3(5.6, 1.1, 0.25), kit.dark, f.translated_local(Vector3(0, 4.7, 2.0)), Kit.STRUCTURE)
	kit.text("METRO", 0.8, kit.glow(c, 2.4), f.translated_local(Vector3(0, 4.7, 2.15)))
	kit.box(Vector3(5.6, 0.07, 0.07), kit.glow(c, 2.6), f.translated_local(Vector3(0, 4.1, 2.12)), Kit.GLOW)
	kit.bar(f * Vector3(3.2, 0, 2.0), f * Vector3(3.2, 6.4, 2.0), 0.08, kit.dark, Kit.STRUCTURE)
	kit.put(M.sphere(0.5), kit.glow(c, 2.4), f.translated_local(Vector3(3.2, 6.7, 2.0)), Kit.GLOW)
	city._light(f * Vector3(0, 3.3, 0.6), Color("ffe8c8").lerp(c, 0.3), 2.4, 9.0, 1.0)
	_solid(m.x, m.y, 5.2, 3.2, 4.0)
	_mark(metro(id), c)

# ---------- red light ----------
## A neon heart in the plane of `f`.
func _heart(f: Transform3D, size: float, look: Dictionary, r := 0.06) -> void:
	var prev := Vector3.ZERO
	for k in 25:
		var t := TAU * k / 24.0
		var p := f * (Vector3(16.0 * pow(sin(t), 3), 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t), 0) * size / 32.0)
		if k:
			kit.bar(prev, p, r, look, Kit.GLOW, 5)
		prev = p

## Lit arch over a road. `f` is centred on the road, x across it.
func _arch(f: Transform3D, word: String, c: Color) -> void:
	for s in [-1.0, 1.0]:
		kit.bar(f * Vector3(s * 5.4, 0, 0), f * Vector3(s * 5.4, 6.6, 0), 0.16, kit.dark, Kit.STRUCTURE, 10)
		kit.bar(f * Vector3(s * 5.15, 0.4, 0), f * Vector3(s * 5.15, 6.4, 0), 0.05, kit.glow(c, 2.6), Kit.GLOW)
		var p := f * Vector3(s * 5.4, 0, 0)
		_solid(p.x, p.z, 0.5, 0.5, 6.0)
	for n in 2:
		var prev := f * Vector3(-5.4 + n * 0.25, 6.4, 0)
		for k in range(1, 15):
			var a := PI * k / 14.0
			var p := f * Vector3(-cos(a) * (5.4 - n * 0.25), 6.4 + sin(a) * (2.4 - n * 0.25), 0)
			kit.bar(prev, p, 0.12 if n == 0 else 0.05, kit.dark if n == 0 else kit.glow(c, 2.6), Kit.STRUCTURE if n == 0 else Kit.GLOW, 6)
			if n == 0:
				kit.put(M.sphere(0.13), kit.glow(Color("ffd0a0"), 3.0), Transform3D(Basis(), p + Vector3(0, 0.2, 0)), Kit.GLOW)
			prev = p
	for turn in [0.0, PI]:
		var g := f * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
		if word:
			kit.box(Vector3(word.length() * 0.62 + 0.6, 1.25, 0.1), kit.dark, g.translated_local(Vector3(0, 6.75, 0.03)), Kit.STRUCTURE)
			kit.text(word, 0.85, kit.glow(c.lerp(Color.WHITE, 0.25), 2.4), g.translated_local(Vector3(0, 6.7, 0.12)))
		_heart(g.translated_local(Vector3(0, 8.05, 0.1)), 1.1, kit.glow(Color("ff3050"), 3.0), 0.05)

func _rouge_court(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	_back_row(i, j, {1: "revue"})
	_marquee(city.doors["%d_%d_1" % [i, j]])
	# a big heart in the middle of the open half
	kit.put(M.cylinder(1.9, 2.2, 0.7, 28), kit.dark, Kit.at(x, 0.55, z + 4.4), Kit.STRUCTURE)
	kit.put(M.cylinder(1.95, 1.95, 0.08, 28), kit.glow(Color("ff2f5e"), 2.0), Kit.at(x, 0.9, z + 4.4), Kit.GLOW)
	for n in 3:
		_heart(Kit.at(x, 3.4, z + 4.4, n * PI / 3.0), 4.4 - n * 0.5, kit.glow([Color("ff2f4a"), Color("ff4aa0"), Color("c83cff")][n], 2.8), 0.08)
	_solid(x, z + 4.4, 3.6, 3.6, 1.0)
	city._light(Vector3(x, 3.6, z + 6.0), Color("ff3a68"), 4.0, 16.0, 1.6)
	for s in [-1.0, 1.0]: # sofas under a canopy, and a bar cart
		var bx: float = x + s * 6.6
		for k in 2:
			kit.put(M.rounded_box(2.6, 0.55, 1.0, 0.2, 0.12), _paint("8a1c3a", 0.7), Kit.at(bx, 0.45, z + 3.0 + k * 5.4), Kit.STRUCTURE)
			kit.put(M.rounded_box(2.6, 0.8, 0.3, 0.12, 0.1), _paint("8a1c3a", 0.7), Kit.at(bx, 0.9, z + 2.6 + k * 6.2), Kit.STRUCTURE)
			kit.block(bx, z + 3.0 + k * 5.4, 2.6, 1.2, 1.2)
			city.hangouts.append({"pos": Vector3(x + s * 12.6, 0, z + 4.0), "n": 2 + k, "night": true} if k else {"pos": Vector3(x + s * 3.4, 0, z + 12.0), "n": 3, "night": false})
	_lanterns(x, z + 6.0, 8.2, 3, Color("ff3048"))
	_velvet_dressing(x, z)

## The front of the Velvet Circuit: a canopy with running bulbs over its door.
func _marquee(d: Dictionary) -> void:
	var f := Transform3D(Basis(Vector3.UP, atan2(d.out.x, d.out.z)), Vector3(d.pos.x, 0, d.pos.z)).translated_local(Vector3(0, 0, -1.15))
	var gold := kit.glow(Color("ffc070"), 2.6)
	kit.box(Vector3(7.6, 0.5, 2.4), kit.dark, f.translated_local(Vector3(0, 5.5, 1.3)), Kit.STRUCTURE)
	kit.box(Vector3(7.2, 0.04, 2.0), kit.glow(Color("ffb890"), 1.4), f.translated_local(Vector3(0, 5.24, 1.3)), Kit.GLOW)
	for k in 25:
		kit.put(M.sphere(0.08), gold, f.translated_local(Vector3(-3.72 + k * 0.31, 5.5, 2.54)), Kit.GLOW)
	for s in [-1.0, 1.0]:
		for k in 7:
			kit.put(M.sphere(0.08), gold, f.translated_local(Vector3(s * 3.84, 5.5, 0.3 + k * 0.34)), Kit.GLOW)
		kit.bar(f * Vector3(s * 3.4, 5.7, 2.2), f * Vector3(s * 3.4, 7.6, 0.1), 0.04, kit.steel)
	kit.text("DANCERS  ·  LIVE BAND", 0.42, kit.glow(Color("ff5a8a"), 2.6), f.translated_local(Vector3(0, 6.05, 2.4)))
	for s in [-1.0, 1.0]: # a rope beside the carpet
		kit.bar(f * Vector3(s * 1.6, 0.2, 1.4), f * Vector3(s * 1.6, 1.3, 1.4), 0.05, kit.steel)
		kit.bar(f * Vector3(s * 1.6, 0.2, 3.4), f * Vector3(s * 1.6, 1.3, 3.4), 0.05, kit.steel)
		kit.cable(f * Vector3(s * 1.6, 1.25, 1.4), f * Vector3(s * 1.6, 1.25, 3.4), 0.25, 0.04)
	kit.box(Vector3(2.6, 0.03, 3.4), _paint("7a1030", 0.95), f.translated_local(Vector3(0, 0.22, 2.0)), Kit.STRUCTURE)
	city._light(f * Vector3(0, 4.6, 1.8), Color("ff9a7a"), 3.0, 9.0, 1.4)

## Signs without words, for the walls that face the court.
func _velvet_dressing(x: float, z: float) -> void:
	for s in [-1.0, 1.0]:
		var f := Kit.at(x + s * 4.0, 0, z - 1.7)
		var c := Color("ff4aa0") if s > 0 else Color("ff8a4a")
		kit.box(Vector3(2.4, 3.0, 0.15), kit.dark, f.translated_local(Vector3(0, 8.0, 0.15)), Kit.STRUCTURE)
		if s > 0: # crescent moon
			for k in 12:
				var a := -1.9 + k * 0.32
				kit.bar(f * Vector3(cos(a + PI) * 0.95, 8.0 + sin(a + PI) * 1.1, 0.3), f * Vector3(cos(a + 0.32 + PI) * 0.95, 8.0 + sin(a + 0.32 + PI) * 1.1, 0.3), 0.07, kit.glow(c, 2.6), Kit.GLOW)
		else: # cocktail glass
			for e in [[Vector2(-0.9, 1.0), Vector2(0.9, 1.0)], [Vector2(-0.9, 1.0), Vector2(0, 0)], [Vector2(0.9, 1.0), Vector2(0, 0)], [Vector2(0, 0), Vector2(0, -1.1)], [Vector2(-0.5, -1.1), Vector2(0.5, -1.1)]]:
				kit.bar(f * Vector3(e[0].x, 8.0 + e[0].y, 0.3), f * Vector3(e[1].x, 8.0 + e[1].y, 0.3), 0.07, kit.glow(c, 2.6), Kit.GLOW)

## Strings of lanterns across an open space.
func _lanterns(x: float, z: float, half: float, rows: int, c: Color) -> void:
	for r in rows:
		var zz := z + (r - (rows - 1) * 0.5) * 4.2
		for s in [-1.0, 1.0]:
			kit.bar(Vector3(x + s * half, 0.2, zz), Vector3(x + s * half, 5.6, zz), 0.07, kit.rusty, Kit.STRUCTURE)
			kit.block(x + s * half, zz, 0.2, 0.2, 5.0)
		kit.cable(Vector3(x - half, 5.6, zz), Vector3(x + half, 5.6, zz), 0.6, 0.02, true)
		var lamp := kit.loose(kit.glow(c, 1.8))
		for k in range(1, 8):
			var t := k / 8.0
			kit.put(M.sphere(0.26), lamp, Kit.at(x - half + t * half * 2.0, 5.3 - 2.4 * t * (1.0 - t), zz), Kit.GLOW)

# ---------- slums ----------
var _bulbs := 0
const SHEETS := ["a8603c", "5a8c8c", "8c8c74", "b48a48", "806450", "4e8064", "a04a40", "6878a0"]

## One hut of sheet metal and doors, sometimes with a second one on top.
func _hut(x: float, z: float, w: float, d: float, id := "") -> void:
	var skin := _paint(kit.pick(SHEETS), 0.7, 0.4, 0.7)
	var h := _rng.randf_range(3.5, 4.0)
	kit.box(Vector3(w, h, d), skin, Kit.at(x, 0.2 + h * 0.5, z), Kit.STRUCTURE)
	for side in 4: # corrugation and patches
		var f: Transform3D = city._side(x, z, w, d, side)
		for k in 7:
			kit.box(Vector3(0.09, h, 0.05), skin, f.translated_local(Vector3((k - 3) * w / 7.4, 0.2 + h * 0.5, 0.02)))
		if side and _rng.randf() < 0.6:
			kit.box(Vector3(1.4, 1.1, 0.06), kit.pick([kit.rusty, kit.card, kit.tarp, kit.green]), f.translated_local(Vector3(_rng.randf_range(-0.8, 0.8), 1.4, 0.07)))
		if side and _rng.randf() < 0.55:
			kit.box(Vector3(0.9, 0.7, 0.08), kit.dark, f.translated_local(Vector3(0.4, 2.5, 0.06)))
			kit.box(Vector3(0.76, 0.56, 0.05), kit.glow(kit.pick([Color("ffa050"), Color("ff8038"), Color("80c8b0")]), 1.0), f.translated_local(Vector3(0.4, 2.5, 0.1)), Kit.GLOW)
	var roof := Kit.at(x, h + 0.36, z) * Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.08, 0.08), 0, _rng.randf_range(-0.08, 0.08))), Vector3.ZERO)
	kit.box(Vector3(w + 0.8, 0.09, d + 0.8), kit.rusty, roof, Kit.STRUCTURE)
	for k in 3:
		kit.put(M.torus(0.22, 0.42), kit.plastic, roof.translated_local(Vector3(_rng.randf_range(-1.4, 1.4), 0.12, _rng.randf_range(-1.4, 1.4))), Kit.LITTER)
	if _rng.randf() < 0.6:
		var up := _paint(kit.pick(SHEETS), 0.7, 0.4, 0.7)
		kit.box(Vector3(w * 0.8, 2.8, d * 0.75), up, Kit.at(x + 0.2, h + 1.8, z - 0.2, _rng.randf_range(-0.07, 0.07)), Kit.STRUCTURE)
		kit.box(Vector3(w * 0.95, 0.08, d * 0.95), kit.rusty, Kit.at(x + 0.2, h + 3.25, z - 0.2), Kit.STRUCTURE)
		kit.box(Vector3(1.0, 0.7, 0.06), kit.glow(Color("ffa050"), 1.1), Kit.at(x + 0.3, h + 2.0, z - 0.2 + d * 0.38 + 0.03), Kit.GLOW)
		kit.bar(Vector3(x - w * 0.45, 0.2, z + d * 0.5 + 0.2), Vector3(x - w * 0.45, h + 1.4, z + d * 0.42), 0.04, kit.rusty)
		kit.bar(Vector3(x - w * 0.45 + 0.5, 0.2, z + d * 0.5 + 0.2), Vector3(x - w * 0.45 + 0.5, h + 1.4, z + d * 0.42), 0.04, kit.rusty)
	_solid(x, z, w, d, h)
	if _rng.randf() < 0.5: # awning on two sticks
		var skin2: Dictionary = kit.pick([kit.tarp, kit.green, kit.rusty, kit.yellow])
		kit.box(Vector3(w * 0.8, 0.05, 1.5), skin2, Kit.at(x, 3.5, z + d * 0.5 + 0.75) * Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3.ZERO), Kit.STRUCTURE)
		for s in [-1.0, 1.0]:
			kit.bar(Vector3(x + s * w * 0.36, 0.2, z + d * 0.5 + 0.35), Vector3(x + s * w * 0.36, 3.45, z + d * 0.5 + 1.3), 0.03, kit.rusty)
	if _rng.randf() < 0.75: # bare bulb by the door
		var c: Color = kit.pick([Color("ffb060"), Color("ff9848"), Color("ffd090"), Color("9ae0c0")])
		var b := Vector3(x + w * 0.36, 2.9, z + d * 0.5 + 0.3)
		kit.put(M.sphere(0.13), kit.glow(c, 6), Transform3D(Basis(), b), Kit.GLOW)
		_bulbs += 1
		if _bulbs % 2 == 0:
			city._light(b + Vector3(0, 0, 0.7), c, 1.8, 8.0, 0.6)
	if _rng.randf() < 0.5:
		kit.put(M.cylinder(0.6, 0.6, 1.1, 14), kit.pick([kit.tarp, kit.plastic, kit.rusty]), Kit.at(x - w * 0.24, h + 0.95, z - d * 0.2), Kit.STRUCTURE)
	elif _rng.randf() < 0.6: # dish
		kit.bar(Vector3(x, h, z - d * 0.3), Vector3(x, h + 1.8, z - d * 0.3), 0.04, kit.rusty)
		kit.put(M.sphere(1.0), kit.paper, Transform3D(Basis.from_euler(Vector3(-0.6, _rng.randf() * TAU, 0)).scaled_local(Vector3(0.6, 0.6, 0.14)), Vector3(x, h + 1.9, z - d * 0.3)))
	kit.litter(x, z + d * 0.5 + 0.8, 1.2, 5)
	var front := Kit.at(x, 0.2, z + d * 0.5)
	kit.box(Vector3(1.5, 3.1, 0.1), kit.dark, front.translated_local(Vector3(0, 1.55, 0.04)), Kit.STRUCTURE)
	kit.box(Vector3(1.25, 2.9, 0.08), kit.pick([kit.tarp, kit.green, kit.rusty]), front.translated_local(Vector3(0, 1.45, 0.1)), Kit.STRUCTURE)
	if id:
		var c := Color("ffa24a")
		var nth: int = city._dealt.get("@shack", 0)
		city._dealt["@shack"] = nth + 1
		var name_: String = SIGNS.shack[nth % 3]
		for s in [-1.0, 1.0]:
			kit.box(Vector3(0.05, 3.0, 0.05), kit.glow(c, 1.8), front.translated_local(Vector3(s * 0.78, 1.5, 0.1)), Kit.GLOW)
		kit.box(Vector3(1.9, 0.5, 0.08), kit.dark, front.translated_local(Vector3(0, 3.35, 0.12)), Kit.STRUCTURE)
		kit.text(name_, 0.36, kit.glow(c, 2.0), front.translated_local(Vector3(0, 3.34, 0.18)))
		city.doors[id] = {"pos": Vector3(x, 0, z + d * 0.5 + 1.05), "out": Vector3(0, 0, 1), "room": "shack", "shape": "hut", "sign": name_, "color": c, "seed": _rng.randi_range(1, 99999)}

func _shacks(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	var homes := 0
	for a in 5:
		for b in 5:
			var hx := x + (a - 2) * 6.2
			var hz := z + (b - 2) * 6.2
			if LIST.K.metro.distance_to(Vector2(hx, hz)) < 5.6 or LIST.K.metro.distance_to(Vector2(hx, hz - 4.5)) < 4.0:
				continue
			if a == 2 and b in [1, 3] or _rng.randf() < 0.12:
				_fire(hx, hz)
				kit.litter(hx, hz, 2.6, 12)
				if b == 3:
					city.hangouts.append({"pos": Vector3(hx + 0.2, 0, hz + 2.4), "n": 2, "night": false})
				continue
			var home := homes < 4 and b > 0 and (a + b * 2) % 3 == 0
			_hut(hx + _rng.randf_range(-0.2, 0.2), hz + _rng.randf_range(-0.15, 0.15), _rng.randf_range(3.6, 4.1), _rng.randf_range(3.6, 4.0), "%d_%d_%d" % [i, j, homes] if home else "")
			if home:
				homes += 1
			if b == 0 and a % 2 == 0: # the row along the road shows its back
				kit.graffiti(Kit.at(hx, 0.6, hz - 2.12, PI))
				kit.put(M.sphere(0.13), kit.glow(Color("ffb060"), 6), Kit.at(hx + 0.8, 3.3, hz - 2.4), Kit.GLOW)
				city._light(Vector3(hx + 0.8, 3.2, hz - 3.2), Color("ff9c50"), 2.4, 10.0, 0.6)
	for k in 5: # washing and bulbs from roof to roof
		var ly := _rng.randf_range(4.7, 5.6)
		var a := Vector3(x + _rng.randf_range(-12, 0), ly, z - 11.0 + k * 5.6)
		var b := a + Vector3(_rng.randf_range(9, 13), _rng.randf_range(-0.4, 0.4), _rng.randf_range(-1, 1))
		kit.cable(a, b, 0.4, 0.02, true)
		var bulb := kit.loose(kit.glow(Color("ffb868"), 4.5))
		for n in range(1, 9):
			var t := n / 9.0
			var p := a.lerp(b, t) - Vector3(0, 1.6 * t * (1.0 - t), 0)
			if k % 2:
				kit.put(M.sphere(0.09), bulb, Transform3D(Basis(), p - Vector3(0, 0.08, 0)), Kit.GLOW)
			else:
				var long := _rng.randf_range(0.7, 1.3)
				kit.box(Vector3(0.75, long, 0.03), kit.loose(kit.pick([kit.tarp, kit.paper, kit.green, _paint("a04a50", 0.95), _paint("4a6aa0", 0.95), _paint("c0a050", 0.95)])), Transform3D(Basis(), p - Vector3(0, long * 0.5, 0)))
	for k in 16: # everyone taps the same line
		var p := Vector3(x + _rng.randf_range(-14, 14), _rng.randf_range(5.2, 7.5), z + _rng.randf_range(-14, 14))
		kit.cable(p, p + Vector3(_rng.randf_range(-9, 9), _rng.randf_range(-1, 1), _rng.randf_range(-9, 9)), 0.7, 0.025, true)
	for s in [-1.0, 1.0]:
		kit.bar(Vector3(x + s * 14.6, 0, z - 14.4), Vector3(x + s * 14.6, 9.0, z - 14.4), 0.14, kit.rusty, Kit.STRUCTURE)

## Oil drum with a fire in it.
func _fire(x: float, z: float) -> void:
	kit.put(M.turned([Vector2(0.4, 0), Vector2(0.42, 0.03), Vector2(0.4, 0.06), Vector2(0.4, 0.33), Vector2(0.425, 0.36), Vector2(0.4, 0.39), Vector2(0.4, 0.69), Vector2(0.425, 0.72), Vector2(0.4, 0.75), Vector2(0.4, 1.04), Vector2(0.42, 1.08), Vector2(0.38, 1.1)], 20), kit.rusty, Kit.at(x, 0.2, z), Kit.STRUCTURE)
	kit.put(M.cylinder(0.36, 0.36, 0.06, 12), kit.glow(Color("ff6a18"), 5), Kit.at(x, 1.28, z), Kit.GLOW)
	for k in 5:
		kit.put(M.turned([Vector2(0.03, -0.35), Vector2(0.13, -0.2), Vector2(0.16, -0.05), Vector2(0.14, 0.08), Vector2(0.095, 0.2), Vector2(0.05, 0.3), Vector2(0.02, 0.37), Vector2(0.0, 0.39)], 12), kit.loose(kit.glow(Color("ff8a28"), 4.5)), Kit.at(x + _rng.randf_range(-0.2, 0.2), 1.55, z + _rng.randf_range(-0.2, 0.2)), Kit.GLOW)
	kit.steam(Vector3(x, 1.6, z), 3.6)
	city._light(Vector3(x, 2.4, z), Color("ff7a28"), 2.2, 9.0, 1.4)
	kit.block(x, z, 0.9, 0.9, 1.3)

func _court(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	# ball court on the south half, homes in containers behind it
	for k in 3:
		kit.pods(x - 10.0 + k * 10.0, z - 9.0, 0.0, 3 + (k * 2) % 3)
		_solid(x - 10.0 + k * 10.0, z - 9.0, 6.2, 2.8, 9.0)
	var line := _paint("a8a294", 0.8)
	for e in [[0.0, 14.0, 20.0, 0.12], [0.0, 1.5, 20.0, 0.12], [-10.0, 7.75, 0.12, 12.5], [10.0, 7.75, 0.12, 12.5], [0.0, 7.75, 0.12, 12.5]]:
		kit.box(Vector3(e[2], 0.02, e[3]), line, Kit.at(x + e[0], 0.215, z + e[1]), Kit.LITTER)
	for s in [-1.0, 1.0]:
		var px: float = x + s * 11.4
		kit.bar(Vector3(px, 0.2, z + 7.75), Vector3(px, 5.6, z + 7.75), 0.13, kit.rusty, Kit.STRUCTURE)
		kit.bar(Vector3(px, 5.0, z + 7.75), Vector3(px - s * 1.3, 5.2, z + 7.75), 0.07, kit.rusty)
		kit.box(Vector3(0.1, 1.7, 2.6), kit.concrete, Kit.at(px - s * 1.3, 5.5, z + 7.75), Kit.STRUCTURE)
		kit.put(M.torus(0.4, 0.47), kit.glow(Color("ff7a30"), 0.8), Kit.at(px - s * 1.9, 5.0, z + 7.75), Kit.GLOW)
		kit.block(px, z + 7.75, 0.4, 0.4, 3.0)
		kit.bar(Vector3(x + s * 12.6, 0.2, z + 1.0), Vector3(x + s * 12.6, 9.0, z + 1.0), 0.1, kit.rusty, Kit.STRUCTURE)
		kit.box(Vector3(0.9, 0.3, 0.5), kit.glow(Color("ffe0b0"), 5), Kit.at(x + s * 12.4, 9.0, z + 1.3), Kit.GLOW)
		city._light(Vector3(x + s * 9.0, 8.0, z + 5.0), Color("ffd8a0"), 3.0, 15.0, 1.4)
	city.hangouts.append({"pos": Vector3(x + 5.0, 0, z + 11.0), "n": 3, "night": false})
	_fire(x - 13.4, z - 3.0)
	kit.bags(x + 13.0, z - 4.0, 9)

## A tower that never got its walls, and has begun to lean.
func _ruin(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	var lean := Transform3D(Basis.from_euler(Vector3(0.05, 0, -0.13)), Vector3(x + 2.0, 0, z - 4.0))
	for n in 8:
		var y := 0.2 + n * 3.9
		kit.box(Vector3(13.0 - n * 0.3, 0.45, 13.0), kit.concrete, lean.translated_local(Vector3(0, y, 0)), Kit.STRUCTURE)
		if n == 7:
			break
		for sx in [-1.0, 0.0, 1.0]:
			for sz in [-1.0, 0.0, 1.0]:
				if n < 5 or _rng.randf() < 0.75:
					kit.box(Vector3(0.7, 3.6, 0.7), kit.concrete, lean.translated_local(Vector3(sx * 5.4, y + 1.95, sz * 5.4)), Kit.STRUCTURE)
		if n and _rng.randf() < 0.8: # squatters
			kit.box(Vector3(3.2, 2.2, 0.08), kit.pick([kit.tarp, kit.green, kit.card]), lean.translated_local(Vector3(_rng.randf_range(-3, 3), y + 1.4, 6.2)))
			kit.put(M.sphere(0.16), kit.glow(Color("ffa850"), 4), lean.translated_local(Vector3(_rng.randf_range(-3, 3), y + 2.6, 5.4)), Kit.GLOW)
		for k in 3:
			kit.bar(lean * Vector3(6.4, y + 0.1, -4.0 + k * 3.4), lean * Vector3(7.6 + _rng.randf(), y + _rng.randf_range(-0.6, 0.4), -4.0 + k * 3.4), 0.03, kit.rusty)
	_solid(x + 3.0, z - 4.0, 14.5, 13.6, 28.0)
	for k in 26: # rubble at its feet
		var p := Vector3(x + _rng.randf_range(-13, 13), 0.3, z + _rng.randf_range(5.0, 8.4))
		kit.box(Vector3(_rng.randf_range(0.4, 1.7), _rng.randf_range(0.2, 0.7), _rng.randf_range(0.4, 1.4)), kit.concrete, Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf())), p))
	kit.block(x, z + 6.6, 26.0, 3.4, 1.0)
	for s in [-1.0, 1.0]: # tents
		var f := Kit.at(x + s * 8.0, 0.2, z + 12.0)
		for e in [-1.0, 1.0]:
			kit.box(Vector3(3.4, 0.05, 2.5), kit.tarp if s > 0 else kit.green, f * Transform3D(Basis(Vector3.RIGHT, e * 0.85), Vector3(0, 0.95, e * 0.8)), Kit.STRUCTURE)
		kit.block(x + s * 8.0, z + 12.0, 3.4, 2.8, 1.5)
	_fire(x, z + 12.0)

# ---------- lantern quarter ----------
func _market(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	_back_row(i, j)
	for a in 4:
		for b in 2:
			kit.stall(x - 12.0 + a * 5.0, z + 3.6 + b * 7.6, 0.0, kit.pick(city.neon))
	_lanterns(x - 4.5, z + 7.4, 9.6, 2, Color("ff8a30"))
	kit.litter(x - 3.0, z + 7.4, 9.0, 40)
	city._light(Vector3(x - 4.0, 4.6, z + 7.4), Color("ffa050"), 3.4, 14.0, 1.6)
	city.hangouts.append({"pos": Vector3(x - 4.5, 0, z + 7.4), "n": 3, "night": false})
	city.hangouts.append({"pos": Vector3(x + 7.4, 0, z + 2.0), "n": 2, "night": false})

## The Last Machine: a cooking robot the size of a house, gilded and lit by candles.
func _statue(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	var gold := kit.worn(Color("c4943a"), 0.3, 0.85, 0.12)
	var red := _paint("6a1c18", 0.4)
	for n in 3:
		kit.box(Vector3(17.0 - n * 2.4, 0.7, 14.0 - n * 2.4), red, Kit.at(x, 0.5 + n * 0.7, z - 3.0), Kit.STRUCTURE)
		kit.box(Vector3(17.1 - n * 2.4, 0.08, 14.1 - n * 2.4), gold, Kit.at(x, 0.85 + n * 0.7, z - 3.0), Kit.STRUCTURE)
	_solid(x, z - 3.0, 17.0, 14.0, 9.0)
	var o := Vector3(x, 2.3, z - 4.0)
	kit.put(M.sphere(1.0), gold, Transform3D(Basis.from_scale(Vector3(4.4, 1.6, 3.2)), o + Vector3(0, 1.2, 0)), Kit.STRUCTURE)
	kit.put(M.sphere(1.0), gold, Transform3D(Basis.from_scale(Vector3(2.7, 3.2, 2.1)), o + Vector3(0, 4.2, 0)), Kit.STRUCTURE)
	kit.put(M.rounded_box(2.9, 2.6, 2.5, 0.7, 0.4), gold, Transform3D(Basis(), o + Vector3(0, 7.0, 0)), Kit.STRUCTURE)
	kit.box(Vector3(2.2, 0.8, 0.1), kit.plastic, Transform3D(Basis(), o + Vector3(0, 8.5, 1.24)), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.put(M.sphere(0.26), kit.glow(Color("ffa040"), 4.5), Transform3D(Basis(), o + Vector3(s * 0.55, 8.5, 1.3)), Kit.GLOW)
		kit.bar(o + Vector3(s * 2.6, 5.6, 0), o + Vector3(s * 3.7, 3.0, 1.2), 0.6, gold, Kit.STRUCTURE, 14)
		kit.bar(o + Vector3(s * 3.7, 3.0, 1.2), o + Vector3(s * 0.9, 2.4, 3.0), 0.5, gold, Kit.STRUCTURE, 14)
		kit.put(M.sphere(0.7), gold, Transform3D(Basis(), o + Vector3(s * 3.7, 3.0, 1.2)), Kit.STRUCTURE)
		kit.put(M.cylinder(0.5, 0.6, 5.2, 14), red, Kit.at(x + s * 12.4, 2.8, z + 5.6), Kit.STRUCTURE)
		kit.put(M.sphere(0.8), kit.glow(Color("ff7a30"), 1.8), Kit.at(x + s * 12.4, 6.0, z + 5.6), Kit.GLOW)
		_solid(x + s * 12.4, z + 5.6, 1.2, 1.2, 5.0)
		city._light(Vector3(x + s * 6.0, 4.0, z + 6.0), Color("ff9040"), 3.0, 14.0, 1.5)
	kit.put(M.cylinder(1.3, 0.9, 0.6, 24), kit.steel, Transform3D(Basis(), o + Vector3(0, 2.7, 3.0)), Kit.STRUCTURE) # the bowl it served from
	kit.put(M.torus(4.6, 4.95), kit.glow(Color("ffb050"), 1.8), Transform3D(Basis(Vector3.RIGHT, PI / 2), o + Vector3(0, 6.4, -2.2)), Kit.GLOW)
	for k in 40:
		var p := Vector3(x + _rng.randf_range(-7.6, 7.6), 0.9, z + 3.4 + _rng.randf_range(-0.3, 0.3))
		var h := _rng.randf_range(0.15, 0.5)
		kit.put(M.cylinder(0.07, 0.07, h, 8), kit.paper, Kit.at(p.x, p.y + h * 0.5, p.z), Kit.LITTER)
		kit.put(M.sphere(0.05), kit.glow(Color("ffb040"), 7), Kit.at(p.x, p.y + h + 0.06, p.z), Kit.GLOW)
	kit.steam(Vector3(x, 0.6, z + 6.0), 5.0)
	city.hangouts.append({"pos": Vector3(x + 6.0, 0, z + 11.0), "n": 2, "night": false})

## Ornate gate with a double roof. `f` is centred on the road, x across it.
func _paifang(f: Transform3D) -> void:
	var red := _paint("8a2a1c", 0.4)
	var tile := _paint("22504a", 0.35)
	for s in [-1.0, 1.0]:
		kit.bar(f * Vector3(s * 5.5, 0, 0), f * Vector3(s * 5.5, 9.4, 0), 0.42, red, Kit.STRUCTURE, 14)
		var p := f * Vector3(s * 5.5, 0, 0)
		_solid(p.x, p.z, 1.0, 1.0, 8.0)
		kit.put(M.sphere(0.4), kit.glow(Color("ff6a28"), 1.9), f.translated_local(Vector3(s * 4.2, 6.1, 0)), Kit.GLOW)
	kit.box(Vector3(13.0, 0.6, 0.6), red, f.translated_local(Vector3(0, 6.9, 0)), Kit.STRUCTURE)
	kit.box(Vector3(9.4, 1.5, 0.3), kit.dark, f.translated_local(Vector3(0, 8.1, 0)), Kit.STRUCTURE)
	for n in 2:
		var w := 14.6 - n * 5.0
		var y := 9.5 + n * 1.7
		for s in [-1.0, 1.0]:
			kit.box(Vector3(w, 0.16, 1.8), tile, f * Transform3D(Basis(Vector3.RIGHT, s * 0.45), Vector3(0, y, s * 0.75)), Kit.STRUCTURE)
			kit.box(Vector3(1.9, 0.18, 2.4), tile, f * Transform3D(Basis(Vector3.BACK, s * 0.5), Vector3(s * (w * 0.5 + 0.6), y + 0.25, 0)), Kit.STRUCTURE)
			kit.box(Vector3(w, 0.06, 0.06), kit.glow(Color("ffb04a"), 2.0), f.translated_local(Vector3(0, y - 0.4, s * 1.55)), Kit.GLOW)
		kit.box(Vector3(w * 0.7, 1.4, 0.4), red, f.translated_local(Vector3(0, y + 0.8, 0)), Kit.STRUCTURE)
	for turn in [0.0, PI]:
		kit.text("LANTERN QUARTER", 0.78, kit.glow(Color("ffc060"), 2.2), f * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO).translated_local(Vector3(0, 8.1, 0.2)))

# ---------- helix heights ----------
func _garden(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	var white := _paint("b8bec6", 0.25, 0.1, 0.0)
	for s in [-1.0, 1.0]: # still pools
		var px: float = x + s * 9.4
		kit.box(Vector3(8.4, 0.55, 14.0), white, Kit.at(px, 0.45, z - 5.6), Kit.STRUCTURE)
		var pool := M.add(city, M.rounded_box(7.6, 0.05, 13.2, 0.1, 0.02), M.pbr(Color("0a2430"), 0.03, 0.6, 0.2), Vector3(px, 0.72, z - 5.6), false)
		pool.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for e in [-1.0, 1.0]:
			kit.box(Vector3(0.08, 0.06, 13.2), kit.glow(Color("a0dcff"), 2.6), Kit.at(px + e * 3.9, 0.76, z - 5.6), Kit.GLOW)
		kit.block(px, z - 5.6, 8.4, 14.0, 0.7)
		city._tree(x + s * 13.4, z + 6.0, Color("cfe8ff"))
		city._tree(x + s * 4.2, z - 12.6, Color("cfe8ff"))
		kit.put(M.rounded_box(4.2, 0.5, 0.9, 0.2, 0.08), white, Kit.at(x + 4.6 + (s + 1.0) * 2.6, 0.5, z + 11.6), Kit.STRUCTURE)
		kit.block(x + 4.6 + (s + 1.0) * 2.6, z + 11.6, 4.2, 0.9, 0.7)
	# the double strand the company is named after
	kit.put(M.cylinder(2.6, 3.0, 0.8, 40), white, Kit.at(x, 0.6, z - 2.0), Kit.STRUCTURE)
	_solid(x, z - 2.0, 5.4, 5.4, 3.0)
	var prev := [Vector3.ZERO, Vector3.ZERO]
	for k in 41:
		var a := k * 0.34
		var y := 1.0 + k * 0.42
		var r := 1.9 - k * 0.016
		var ends := []
		for s in 2:
			var p := Vector3(x + cos(a + s * PI) * r, y, z - 2.0 + sin(a + s * PI) * r)
			if k:
				kit.bar(prev[s], p, 0.2, white, Kit.STRUCTURE, 10)
			prev[s] = p
			ends.append(p)
		if k % 2 == 0:
			kit.bar(ends[0], ends[1], 0.06, kit.glow(Color("7fd4ff") if k % 4 else Color("e8f6ff"), 2.6), Kit.GLOW)
	city._light(Vector3(x, 8.0, z + 1.4), Color("a8dcff"), 3.6, 18.0, 1.4)
	kit.camera_(Kit.at(x - 14.6, 0, z + 14.6, 0.8), 5.0)
	kit.bar(Vector3(x - 14.6, 0.2, z + 14.6), Vector3(x - 14.6, 5.3, z + 14.6), 0.07, kit.steel)
	city.hangouts.append({"pos": Vector3(x + 8.0, 0, z + 8.6), "n": 2, "night": false})

## Planters with clipped hedges, instead of rubbish, between tidy buildings.
func planters(cx: float, cz: float) -> void:
	for arm in 4:
		var f := Transform3D(Basis(Vector3.UP, arm * PI / 2), Vector3(cx, 0, cz))
		var p := f * Vector3(0, 0, 11.6)
		kit.put(M.rounded_box(1.1, 0.6, 1.1, 0.15, 0.06), _paint("b8bec6", 0.3, 0.1, 0.0), Kit.at(p.x, 0.2, p.z), Kit.STRUCTURE)
		kit.put(M.sphere(0.75), _paint("24543a", 0.8, 0.0, 0.0), Kit.at(p.x, 1.35, p.z), Kit.STRUCTURE)
		kit.box(Vector3(1.2, 0.05, 1.2), kit.glow(Color("c8ecff"), 2.0), Kit.at(p.x, 0.24, p.z), Kit.GLOW)
		if arm % 2 == 0:
			kit.block(p.x, p.z, 0.5, 0.5, 1.6)

# ---------- greenbelt ----------
func _leaves(p: Vector3, h: float, n: int, skin: Dictionary) -> void:
	for k in n:
		var f := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(0.15, 0.9)), p)
		var long := h * _rng.randf_range(0.5, 1.0)
		kit.box(Vector3(h * 0.09, long, 0.02), skin, f.translated_local(Vector3(0, long * 0.5, 0)))

func _dome(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	var r := 10.6
	kit.put(M.cylinder(r + 0.3, r + 0.5, 1.0, 48), kit.concrete, Kit.at(x, 0.6, z), Kit.STRUCTURE)
	for k in 14:
		var a := TAU * k / 14.0
		var prev := Vector3(x + cos(a) * r, 1.0, z + sin(a) * r)
		for n in range(1, 7):
			var e := PI * 0.5 * n / 6.0
			var p := Vector3(x + cos(a) * cos(e) * r, 1.0 + sin(e) * r, z + sin(a) * cos(e) * r)
			kit.bar(prev, p, 0.1, kit.steel, Kit.STRUCTURE)
			prev = p
	for n in range(0, 6):
		var e := PI * 0.5 * n / 6.0
		kit.put(M.torus(cos(e) * r - 0.09, cos(e) * r + 0.09), kit.steel, Kit.at(x, 1.0 + sin(e) * r, z), Kit.STRUCTURE)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.9, 0.8, 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.3
	var bubble := M.add(city, M.sphere(r), glass, Vector3(x, 1.0, z), false)
	bubble.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	kit.put(M.cylinder(r - 0.4, r - 0.4, 0.1, 40), _paint("2a2018", 0.95), Kit.at(x, 1.14, z), Kit.STRUCTURE)
	var greens := [_paint("2f7a3a", 0.7), _paint("5a8a2a", 0.7), _paint("1f5a40", 0.7)]
	for k in 60:
		var a := _rng.randf() * TAU
		var q := sqrt(_rng.randf()) * (r - 1.6)
		_leaves(Vector3(x + cos(a) * q, 1.15, z + sin(a) * q), _rng.randf_range(0.9, 2.6), 9, greens[k % 3])
	for e in [Vector2(-3.4, 1.5), Vector2(3.0, 3.0), Vector2(1.0, -4.0)]: # real trees, the last ones
		kit.put(M.cylinder(0.2, 0.42, 5.0, 10), _paint("4a3626", 0.9), Kit.at(x + e.x, 3.6, z + e.y), Kit.STRUCTURE)
		for k in 6:
			kit.put(M.sphere(1.0), greens[k % 3], Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.9, 1.5)), Vector3(x + e.x + _rng.randf_range(-1.3, 1.3), 6.4 + _rng.randf_range(-0.7, 1.2), z + e.y + _rng.randf_range(-1.3, 1.3))), Kit.STRUCTURE)
	for a in [0.0, 2.1, 4.2]:
		city._light(Vector3(x + cos(a) * 5.0, 6.0, z + sin(a) * 5.0), Color("e8b0ff") if a else Color("a8ffb0"), 3.0, 13.0, 1.2)
	for e in [Vector2(20.0, 9.0), Vector2(9.0, 20.0), Vector2(15.6, 15.6)]:
		_solid(x, z, e.x, e.y, 9.0)
	city.hangouts.append({"pos": Vector3(x - 11.0, 0, z + 12.0), "n": 2, "night": false})

func _glasshouses(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	var greens := [_paint("3a8a40", 0.7), _paint("6a9a30", 0.7), _paint("8a3a5a", 0.7)]
	for n in 3:
		var hx := x + (n - 1) * 10.0
		var w := 6.0
		for k in 8:
			var kz := z - 12.0 + k * 24.0 / 7.0
			for s in [-1.0, 1.0]:
				kit.bar(Vector3(hx + s * w * 0.5, 0.2, kz), Vector3(hx + s * w * 0.5, 3.2, kz), 0.07, kit.steel, Kit.STRUCTURE)
				kit.bar(Vector3(hx + s * w * 0.5, 3.2, kz), Vector3(hx, 5.0, kz), 0.07, kit.steel, Kit.STRUCTURE)
		for s in [-1.0, 1.0]:
			for y in [0.25, 1.7, 3.2]:
				kit.bar(Vector3(hx + s * w * 0.5, y, z - 12.0), Vector3(hx + s * w * 0.5, y, z + 12.0), 0.05, kit.steel, Kit.STRUCTURE)
			kit.box(Vector3(1.8, 0.8, 23.0), _paint("8a9088", 0.5), Kit.at(hx + s * 1.5, 0.6, z), Kit.STRUCTURE)
			kit.box(Vector3(0.12, 0.06, 22.0), kit.glow(Color("ff4ac8"), 2.8), Kit.at(hx + s * 1.5, 3.1, z), Kit.GLOW)
			for k in 20:
				_leaves(Vector3(hx + s * 1.5 + _rng.randf_range(-0.4, 0.4), 1.0, z - 11.0 + k * 1.15), 1.0, 7, greens[n])
		kit.bar(Vector3(hx, 5.0, z - 12.0), Vector3(hx, 5.0, z + 12.0), 0.08, kit.steel, Kit.STRUCTURE)
		city._light(Vector3(hx, 3.0, z), Color("ff60d0"), 2.6, 13.0, 1.4)
		_solid(hx, z, w + 0.2, 24.2, 5.0)

# ---------- smelter ----------
func _furnace(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	var a := Vector3(x - 7.0, 0, z - 7.0)
	kit.put(M.cylinder(3.4, 4.6, 14.0, 32), kit.rusty, Kit.at(a.x, 7.0, a.z), Kit.STRUCTURE)
	kit.put(M.cylinder(2.2, 3.4, 8.0, 32), kit.dark, Kit.at(a.x, 18.0, a.z), Kit.STRUCTURE)
	kit.put(M.cylinder(2.6, 2.2, 1.6, 32), kit.rusty, Kit.at(a.x, 22.8, a.z), Kit.STRUCTURE)
	kit.put(M.cylinder(2.1, 2.1, 0.2, 24), kit.glow(Color("ff5a10"), 6), Kit.at(a.x, 23.6, a.z), Kit.GLOW)
	for y in [3.0, 6.5, 10.0, 13.6, 17.0, 20.6]:
		var r := lerpf(4.7, 2.6, y / 22.0) + 0.2
		kit.put(M.cylinder(r, r, 0.35, 32), kit.steel, Kit.at(a.x, y, a.z), Kit.STRUCTURE)
	for k in 10: # taps glowing through the shell
		var an := TAU * k / 10.0
		kit.put(M.sphere(0.34), kit.glow(Color("ff7a18"), 5), Kit.at(a.x + cos(an) * 4.35, 4.6, a.z + sin(an) * 4.35), Kit.GLOW)
	for k in 3: # hot blast pipes to the stoves
		var p := Vector3(a.x + 5.4, 0, a.z - 4.6 + k * 4.4)
		kit.put(M.cylinder(1.2, 1.2, 11.0, 20), kit.steel if k % 2 else kit.rusty, Kit.at(p.x, 5.7, p.z), Kit.STRUCTURE)
		kit.put(M.sphere(1.2), kit.rusty, Kit.at(p.x, 11.2, p.z), Kit.STRUCTURE)
		kit.bar(Vector3(p.x, 11.6, p.z), Vector3(a.x + 2.2, 15.4, a.z), 0.4, kit.pipe, Kit.STRUCTURE, 10)
	kit.steam(Vector3(a.x, 23.6, a.z), 15.0)
	_solid(a.x, a.z, 9.4, 9.4, 22.0)
	_solid(a.x + 5.4, a.z, 2.6, 11.6, 11.0)
	# cooling tower
	var b := Vector3(x + 9.0, 0, z - 6.8)
	var waist := [6.2, 5.4, 4.8, 4.4, 4.2, 4.2, 4.4, 4.7]
	for n in 7:
		kit.put(M.cylinder(waist[n + 1], waist[n], 3.6, 40), kit.concrete, Kit.at(b.x, 2.0 + n * 3.6, b.z), Kit.STRUCTURE)
	kit.put(M.cylinder(4.3, 4.3, 0.1, 32), kit.dark, Kit.at(b.x, 25.0, b.z), Kit.STRUCTURE)
	kit.put(M.torus(4.7, 4.95), kit.glow(Color("ff3020"), 2.4), Kit.at(b.x, 25.4, b.z), Kit.GLOW)
	kit.steam(Vector3(b.x, 24.5, b.z), 24.0)
	_solid(b.x, b.z, 11.4, 11.4, 25.0)
	# slag runs out along a channel
	kit.box(Vector3(2.2, 0.5, 11.0), kit.concrete, Kit.at(a.x, 0.4, z + 3.2), Kit.STRUCTURE)
	kit.box(Vector3(1.4, 0.1, 10.8), kit.glow(Color("ff5a10"), 5), Kit.at(a.x, 0.68, z + 3.2), Kit.GLOW)
	kit.put(M.cylinder(2.0, 1.5, 1.6, 24), kit.rusty, Kit.at(a.x, 1.0, z + 9.6), Kit.STRUCTURE)
	kit.put(M.cylinder(1.7, 1.7, 0.08, 24), kit.glow(Color("ff6a14"), 6), Kit.at(a.x, 1.76, z + 9.6), Kit.GLOW)
	kit.block(a.x, z + 4.2, 3.4, 13.4, 1.6)
	city._light(Vector3(a.x, 3.0, z + 3.0), Color("ff6a20"), 5.0, 17.0, 1.8)
	city._light(Vector3(a.x, 25.0, a.z), Color("ff6a20"), 5.0, 22.0, 2.0)
	for k in 9: # ore bridge over the road to the tank yard
		var p := Vector3(x + 15.0 + k * 3.0, 11.0, z - 14.4)
		kit.box(Vector3(3.0, 1.7, 2.2), kit.rusty, Kit.at(p.x, p.y, p.z), Kit.STRUCTURE)
		kit.box(Vector3(2.0, 0.4, 2.3), kit.glow(Color("ff9040"), 0.7), Kit.at(p.x, p.y + 0.2, p.z), Kit.GLOW)
	kit.barrels(x + 1.4, z + 3.6, 6)
	city.hangouts.append({"pos": Vector3(x + 1.6, 0, z + 11.0), "n": 2, "night": false})

func _tanks(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p := Vector3(x + sx * 7.8, 0, z + sz * 7.8)
			kit.put(M.sphere(4.4), kit.steel if sx * sz > 0 else kit.rusty, Kit.at(p.x, 7.0, p.z), Kit.STRUCTURE)
			kit.put(M.torus(4.4, 4.65), kit.dark, Kit.at(p.x, 7.0, p.z), Kit.STRUCTURE)
			kit.put(M.torus(4.5, 4.58), kit.glow(Color("ff7a20"), 2.0), Kit.at(p.x, 7.3, p.z), Kit.GLOW)
			for k in 8:
				var a := TAU * k / 8.0
				kit.bar(Vector3(p.x + cos(a) * 4.2, 0.2, p.z + sin(a) * 4.2), Vector3(p.x + cos(a) * 4.0, 6.6, p.z + sin(a) * 4.0), 0.14, kit.rusty, Kit.STRUCTURE)
			_solid(p.x, p.z, 8.6, 8.6, 11.0)
			kit.text("GAS", 1.5, _paint("201814", 0.9), Kit.at(p.x, 6.6, p.z + 4.45), Kit.LITTER)
	for k in 4:
		kit.bar(Vector3(x - 14, 5.2 + k * 0.7, z + (k - 1.5) * 0.7), Vector3(x + 14, 5.2 + k * 0.7, z + (k - 1.5) * 0.7), 0.26, [kit.pipe, kit.rusty, kit.steel, kit.pipe][k], Kit.STRUCTURE, 10)
	# a flare stack burning off what is left
	kit.bar(Vector3(x, 0.2, z), Vector3(x, 26.0, z), 0.45, kit.rusty, Kit.STRUCTURE, 12)
	for k in 5:
		kit.put(M.cylinder(0.0, 0.9 - k * 0.1, 3.6 + k, 8), kit.loose(kit.glow(Color("ff8a28"), 5.0)), Kit.at(x + _rng.randf_range(-0.4, 0.4), 28.0 + k * 0.6, z + _rng.randf_range(-0.4, 0.4)), Kit.GLOW)
	city._light(Vector3(x, 28.0, z), Color("ff7a28"), 7.0, 34.0, 2.0)
	_solid(x, z, 1.2, 1.2, 20.0)

# ---------- docks ----------
const CANS := ["8a3a2a", "2f5a6a", "6a6a3a", "4a4e54", "a0602a", "2f6a54", "5a3a5a"]

func _can(x: float, y: float, z: float) -> void:
	var skin := _paint(kit.pick(CANS), 0.55, 0.3, 0.45)
	kit.box(Vector3(6.1, 2.5, 2.45), skin, Kit.at(x, y + 1.25, z), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		for k in 10:
			kit.box(Vector3(0.2, 2.2, 0.06), skin, Kit.at(x - 2.7 + k * 0.6, y + 1.25, z + s * 1.24))
		kit.box(Vector3(0.08, 2.5, 2.5), kit.dark, Kit.at(x + s * 3.05, y + 1.25, z))
	if _rng.randf() < 0.4:
		kit.text(kit.pick(["LUMINA LINE", "HELIX", "SYNTHCO", "ORBIS"]), 0.62, kit.paper, Kit.at(x, y + 1.5, z + 1.29), Kit.LITTER)

## Rows of containers with gaps to walk through.
func _rows(x: float, zs: Array, most: int) -> void:
	for z in zs:
		var gap := _rng.randi_range(0, 3)
		for k in 4:
			if k == gap:
				continue
			var n := _rng.randi_range(1, most)
			for y in n:
				_can(x - 9.9 + k * 6.6, 0.2 + y * 2.52, z)
			_solid(x - 9.9 + k * 6.6, z, 6.3, 2.6, n * 2.5)

func _yard(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	_rows(x, [z - 11.5, z - 5.4], 4)
	_rows(x, [z + 1.6], 3)
	kit.barrels(x - 12.0, z + 6.0, 6)
	kit.boxes(x - 7.0, z + 6.4, 5)
	city._light(Vector3(x, 6.0, z + 8.0), Color("ffc080"), 3.0, 15.0, 1.6)
	city.hangouts.append({"pos": Vector3(x - 5.0, 0, z + 11.0), "n": 3, "night": false})

## Containers under a harbour crane whose arm reaches out over the water.
func _crane(i: int, j: int) -> void:
	var x := i * 40.0
	var z := j * 40.0
	_rows(x, [z - 6.0, z + 1.0], 3)
	var skin := _paint("b0541e" if i == 1 else "2f6a80", 0.5, 0.3, 0.45)
	var top := 25.0
	for sx in [-1.0, 1.0]:
		for lz in [-11.6, 12.6]:
			var p := Vector3(x + sx * 9.0, 0, z + lz)
			kit.box(Vector3(1.1, top, 1.1), skin, Kit.at(p.x, top * 0.5, p.z), Kit.STRUCTURE)
			kit.box(Vector3(2.4, 1.0, 1.8), kit.dark, Kit.at(p.x, 0.7, p.z), Kit.STRUCTURE)
			_solid(p.x, p.z, 2.4, 1.8, 24.0)
		kit.bar(Vector3(x + sx * 9.0, 3.0, z - 11.6), Vector3(x + sx * 9.0, top - 2.0, z + 12.6), 0.3, skin, Kit.STRUCTURE)
		kit.box(Vector3(1.0, 1.6, 74.0), skin, Kit.at(x + sx * 4.2, top + 0.6, z + 20.0), Kit.STRUCTURE)
		for k in 12:
			kit.bar(Vector3(x + sx * 4.2, top + 1.2, z - 16.0 + k * 6.0), Vector3(x + sx * 4.2, top + 4.0, z - 13.0 + k * 6.0), 0.12, skin)
			kit.bar(Vector3(x + sx * 4.2, top + 4.0, z - 13.0 + k * 6.0), Vector3(x + sx * 4.2, top + 1.2, z - 10.0 + k * 6.0), 0.12, skin)
		kit.bar(Vector3(x + sx * 4.2, top + 12.0, z + 6.0), Vector3(x + sx * 4.2, top + 1.6, z + 54.0), 0.14, kit.steel, Kit.STRUCTURE)
		kit.bar(Vector3(x + sx * 9.0, top, z + 12.0), Vector3(x + sx * 4.2, top + 12.0, z + 6.0), 0.4, skin, Kit.STRUCTURE)
		kit.put(M.sphere(0.3), kit.glow(Color("ff2030"), 7), Kit.at(x + sx * 4.2, top + 12.4, z + 6.0), Kit.GLOW)
	for lz in [-11.6, 12.6]:
		kit.box(Vector3(19.0, 1.4, 1.2), skin, Kit.at(x, top - 0.4, z + lz), Kit.STRUCTURE)
	var cab := Vector3(x, top - 2.0, z + 24.0)
	kit.box(Vector3(3.4, 2.6, 3.4), kit.dark, Kit.at(cab.x, cab.y, cab.z), Kit.STRUCTURE)
	kit.box(Vector3(3.0, 1.0, 0.1), kit.glow(Color("ffc070"), 1.6), Kit.at(cab.x, cab.y + 0.2, cab.z + 1.75), Kit.GLOW)
	for sx in [-2.0, 2.0]:
		kit.bar(Vector3(x + sx, top, z + 30.0), Vector3(x + sx, 13.6, z + 30.0), 0.05, kit.cable_mat, Kit.STRUCTURE)
	_can(x, 11.0, z + 30.0)
	for sx in [-1.0, 1.0]:
		kit.box(Vector3(1.4, 0.4, 0.8), kit.glow(Color("fff0d0"), 6), Kit.at(x + sx * 8.0, top - 1.4, z + 12.0), Kit.GLOW)
	city._light(Vector3(x, 14.0, z + 8.0), Color("ffe0b0"), 5.0, 26.0, 1.6)

func _harbour() -> void:
	# the quay, with water from the wall to the horizon
	var wm := ShaderMaterial.new()
	wm.shader = WATER
	wm.set_shader_parameter("noise", city._grime)
	wm.set_shader_parameter("grain_normal", city._normal)
	var sea := PlaneMesh.new()
	sea.size = Vector2(1400, 520)
	M.add(city, sea, wm, Vector3(0, -2.4, 186.0 + 260.0), false)
	kit.box(Vector3(700.0, 3.4, 1.4), kit.concrete, Kit.at(0, -1.5, 186.0), Kit.STRUCTURE)
	for k in 47:
		var x := -184.0 + k * 8.0
		kit.bar(Vector3(x, 0, 185.4), Vector3(x, 1.3, 185.4), 0.07, kit.rusty, Kit.STRUCTURE)
		if k < 46:
			for y in [0.7, 1.3]:
				kit.bar(Vector3(x, y, 185.4), Vector3(x + 8.0, y, 185.4), 0.04, kit.rusty, Kit.STRUCTURE)
		if k % 4 == 1:
			kit.put(M.cylinder(0.35, 0.3, 0.9, 12), kit.dark, Kit.at(x + 2.0, 0.45, 184.8), Kit.STRUCTURE)
			kit.put(M.sphere(0.12), kit.glow(Color("ffa040"), 5), Kit.at(x, 1.45, 185.4), Kit.GLOW)
	# a freighter that has not paid its harbour fees
	var s := Vector3(82.0, -2.6, 206.0)
	kit.put(M.prism(M.outline(112, 21, 9, 5), 9.5, true, 0.3, true), _paint("3a1c1a", 0.6, 0.2, 0.7), Transform3D(Basis(), s), Kit.STRUCTURE)
	kit.put(M.prism(M.outline(112.4, 21.4, 9.2, 5), 0.6, true, 0.1, true), kit.dark, Transform3D(Basis(), s + Vector3(0, 9.4, 0)), Kit.STRUCTURE)
	kit.box(Vector3(12, 15, 16), kit.concrete, Transform3D(Basis(), s + Vector3(-44, 17, 0)), Kit.STRUCTURE)
	kit.box(Vector3(14, 3, 19), kit.dark, Transform3D(Basis(), s + Vector3(-43, 25.5, 0)), Kit.STRUCTURE)
	for y in 4:
		for k in 5:
			kit.box(Vector3(1.0, 0.9, 0.1), kit.glow(Color("ffc880"), 1.4 if _rng.randf() < 0.6 else 0.1), Transform3D(Basis(), s + Vector3(-48 + k * 2.2, 12.5 + y * 3.0, -8.05)), Kit.GLOW)
	kit.box(Vector3(12, 1.2, 0.1), kit.glow(Color("a8e0ff"), 1.4), Transform3D(Basis(), s + Vector3(-43, 25.8, -9.55)), Kit.GLOW)
	kit.bar(s + Vector3(-46, 27, 0), s + Vector3(-46, 38, 0), 0.25, kit.steel, Kit.STRUCTURE)
	kit.put(M.sphere(0.4), kit.glow(Color("ff2030"), 7), Transform3D(Basis(), s + Vector3(-46, 38, 0)), Kit.GLOW)
	for a in 11:
		for b in 3:
			for y in _rng.randi_range(1, 4):
				_can(s.x - 30.0 + a * 7.0, 7.4 + y * 2.52, s.z - 5.6 + b * 5.4)
	kit.text("MV PATIENCE", 1.8, kit.paper, Transform3D(Basis(Vector3.UP, PI), s + Vector3(34, 6.4, -10.7)), Kit.GLOW)
	kit.text("PATIENCE", 2.2, kit.paper, Transform3D(Basis(Vector3.UP, PI), s + Vector3(-22, 5.6, -10.7)), Kit.GLOW)
	kit.box(Vector3(94, 1.6, 0.12), _paint("8a2a20", 0.6, 0.1, 0.5), Transform3D(Basis(), s + Vector3(0, 1.4, -10.56)), Kit.STRUCTURE)
	kit.box(Vector3(94, 0.12, 0.14), kit.paper, Transform3D(Basis(), s + Vector3(0, 2.3, -10.58)), Kit.STRUCTURE)
	for k in 23:
		var hx := -44.0 + k * 4.0
		kit.box(Vector3(0.1, 6.6, 0.1), kit.rusty, Transform3D(Basis(), s + Vector3(hx, 5.8, -10.56)), Kit.STRUCTURE)
		kit.put(M.cylinder(0.3, 0.3, 0.1, 14), kit.glow(Color("ffd090"), 1.6 if _rng.randf() < 0.6 else 0.05), Transform3D(Basis(Vector3.RIGHT, PI / 2), s + Vector3(hx + 2.0, 7.4, -10.56)), Kit.GLOW)
		kit.bar(s + Vector3(hx, 9.8, -10.3), s + Vector3(hx, 10.9, -10.3), 0.04, kit.paper)
	kit.bar(s + Vector3(-46, 10.9, -10.3), s + Vector3(46, 10.9, -10.3), 0.04, kit.paper)
	for k in 3: # mooring lines, and a gangway nobody lowers
		kit.cable(s + Vector3(-34 + k * 34.0, 9.4, -10.4), Vector3(s.x - 40.0 + k * 34.0, 0.8, 185.2), 1.6, 0.06, false)
	kit.box(Vector3(1.4, 0.14, 11.0), kit.steel, Transform3D(Basis(Vector3.RIGHT, 0.75), s + Vector3(6, 6.6, -14.6)), Kit.STRUCTURE)
	# lamps along the quay
	for k in 7:
		var x := -48.0 + k * 34.0
		kit.bar(Vector3(x, 0, 184.6), Vector3(x, 6.4, 184.6), 0.1, kit.rusty, Kit.STRUCTURE)
		kit.bar(Vector3(x, 6.4, 184.6), Vector3(x, 6.6, 183.2), 0.07, kit.rusty, Kit.STRUCTURE)
		kit.box(Vector3(0.4, 0.1, 0.9), kit.glow(Color("ffb868"), 5), Kit.at(x, 6.5, 183.4), Kit.GLOW)
		city._light(Vector3(x, 5.8, 183.2), Color("ffb060"), 3.0, 15.0, 1.4)
	# buoys and far lights
	for k in 14:
		var p := Vector3(-170.0 + k * 27.0, -2.0, 225.0 + _rng.randf_range(0, 60))
		kit.put(M.cylinder(0.2, 0.8, 1.8, 10), kit.tarp, Transform3D(Basis(), p), Kit.STRUCTURE)
		kit.put(M.sphere(0.28), kit.glow(Color("ff3028") if k % 2 else Color("40ff90"), 6), Transform3D(Basis(), p + Vector3(0, 1.3, 0)), Kit.GLOW)

# ---------- streets, gates and the edge of the map ----------
func _streets() -> void:
	var n := 0
	for a in range(-HALF, HALF):
		for b in range(-HALF, HALF):
			var x := a * 40.0 + 20.0
			var z := b * 40.0 + 20.0
			if absf(x) < 100.0 and absf(z) < 100.0:
				continue
			n += 1
			var id := letter(a if x < 0 else a + 1, b if z < 0 else b + 1)
			dress_as(id)
			var lamps: Array = LIST[id].get("lamp", ["ff9238"])
			var c: String = lamps[n % lamps.size()]
			city._lamp(x, z, Color(c) if c else Color("ff9238"), false, c != "")
			if not city.tidy:
				for o in [Vector2(4.1, 14), Vector2(-4.1, -12), Vector2(12, 4.1), Vector2(-13, -4.1)]:
					kit.litter(x + o.x, z + o.y, 0.5 if absf(o.x) < 5.0 else 3.0, 8 if id == "K" else 4, 0.012)
				if n % 2:
					kit.steam(Vector3(x + 1.5, 0.02, z + 10.0), 4.6)
			if id == "K":
				_fire(x - 6.2, z + 6.2)
	# what hangs over the roads
	for j in range(-HALF, HALF + 1):
		for i in range(-HALF, HALF + 1):
			if maxi(absi(i), absi(j)) <= CORE:
				continue
			var id := letter(i, j)
			dress_as(id)
			city.lantern_share = LIST[id].lanterns
			for k in LIST[id].spans:
				var o := _rng.randf_range(-13, 13)
				var y := _rng.randf_range(8.0, 12.0)
				if k % 2 == 0 and i < HALF:
					city._span(Vector3(i * 40.0 + 13.6, y, j * 40.0 + o), Vector3(i * 40.0 + 26.4, y + _rng.randf_range(-1, 1), j * 40.0 + o + _rng.randf_range(-2, 2)))
				elif j < HALF:
					city._span(Vector3(i * 40.0 + o, y, j * 40.0 + 13.6), Vector3(i * 40.0 + o + _rng.randf_range(-2, 2), y + _rng.randf_range(-1, 1), j * 40.0 + 26.4))
	city.lantern_share = 0.3
	# the strip: lit arches down the middle road of the red light district
	var words := ["RED LIGHT", "", "ALL NIGHT", "", "ROUGE"]
	for k in 5:
		_arch(Kit.at(-140.0, 0, -50.0 + k * 22.0 + (-2.0 if k == 3 else 0.0)), words[k], Color("ff2f5e") if k % 2 == 0 else Color("ff4aa0"))

## Joins two blocks: pavement over the street, a low building between the houses, and a yard where doors need room.
func _join(s: Vector3i, east: bool) -> void:
	var at := Vector3(s.x * 40.0 + (20.0 if east else 0.0), 0, s.y * 40.0 + (0.0 if east else 20.0))
	var id := letter(s.x, s.y)
	dress_as(id)
	var turn := 0.0 if east else PI / 2
	var paving: ShaderMaterial = city._ground_mat(Color(LIST[id].get("paving", "3b383f")), 1, 0)
	paving.set_shader_parameter("joined", 1.0 if east else 2.0)
	M.add(city, M.prism(M.outline(17.0, 30.9, 0.4), 0.197, true, 0.02), paving, at).rotation.y = turn
	var f := Transform3D(Basis(Vector3.UP, turn), at) # z runs along the old street
	for half in [0.0, PI]:
		M.add(city, M.kerb_strip(17.0), city._kerb_mat, at).basis = Basis(Vector3.UP, turn + half)
		city.get_child(-1).position += Basis(Vector3.UP, turn + half).z * 15.7
	for half in [-1, 1]:
		var c := f * Vector3(0, 0, half * 7.5)
		var here: int = signi(roundi(c.z - at.z if east else c.x - at.x))
		if s.z == 0 or s.z == here:
			if s.z == 0 and half == 1:
				continue # one building covers both halves
			var long := 25.4 if s.z == 0 else 12.0
			var mid := at if s.z == 0 else c
			var o := Vector2(0, here) if east else Vector2(here, 0)
			var side := (0 if here > 0 else 2) if east else (1 if here > 0 else 3)
			city._building({"x": mid.x, "z": mid.z, "w": 12.9 if east else long, "d": long if east else 12.9, "o": o, "shape": ["works", "crammed", "slab"][absi(s.x * 3 + s.y) % 3],
				"id": "%s_%d_%d" % ["e" if east else "s", s.x, s.y], "bare": false, "door_to": side, "h": _rng.randf_range(9.2, 11.8)})
		else:
			_yard_corner(c, turn)

## A tree in a planter with benches round it, in the middle of what is left of a street.
func _yard_corner(c: Vector3, turn: float) -> void:
	kit.put(M.turned([Vector2(1.0, 0.2), Vector2(1.02, 0.3), Vector2(1.1, 0.62), Vector2(1.17, 0.78), Vector2(1.17, 0.88), Vector2(1.12, 0.92), Vector2(1.0, 0.92), Vector2(0.96, 0.84), Vector2(0.0, 0.86)], 28), kit.concrete, Kit.at(c.x, 0, c.z), Kit.STRUCTURE)
	kit.put(M.cylinder(1.185, 1.185, 0.05, 28), kit.glow(kit.pick(city.neon), 1.6), Kit.at(c.x, 0.83, c.z), Kit.GLOW)
	kit.bar(Vector3(c.x, 0.8, c.z), Vector3(c.x + 0.2, 4.0, c.z + 0.1), 0.13, kit.rusty, Kit.STRUCTURE, 12)
	for k in 7:
		var a := TAU * k / 7.0
		var r := _rng.randf_range(0.5, 1.1)
		kit.put(M.sphere(_rng.randf_range(0.7, 1.05)), _paint("2c5238", 0.85, 0.0, 0.0), Kit.at(c.x + cos(a) * r, 4.0 + _rng.randf_range(-0.4, 0.9), c.z + sin(a) * r), Kit.STRUCTURE)
	_solid(c.x, c.z, 2.3, 2.3, 1.2)
	for s in [-1.0, 1.0]:
		var p := c + Basis(Vector3.UP, turn) * Vector3(0, 0, s * 2.3)
		var b := Kit.at(p.x, 0, p.z, turn)
		for k in 4: # slats with round edges on bent legs
			kit.put(M.rounded_box(2.2, 0.06, 0.13, 0.06, 0.025), _paint("6a4630", 0.65), b.translated_local(Vector3(0, 0.74, (k - 1.5) * 0.155)), Kit.STRUCTURE)
		for e in [-0.85, 0.85]:
			kit.bar(b * Vector3(e, 0.2, -0.26), b * Vector3(e, 0.72, -0.2), 0.035, kit.dark, Kit.DETAIL, 8)
			kit.bar(b * Vector3(e, 0.2, 0.26), b * Vector3(e, 0.72, 0.2), 0.035, kit.dark, Kit.DETAIL, 8)
			kit.bar(b * Vector3(e, 0.71, -0.28), b * Vector3(e, 0.71, 0.28), 0.035, kit.dark, Kit.DETAIL, 8)
		var wide := absf(cos(turn)) > 0.5
		kit.block(p.x, p.z, 2.2 if wide else 0.6, 0.6 if wide else 2.2, 0.8)

## Signs over the roads that lead out of the core. The back shows the way home.
func _gates() -> void:
	_paifang(Kit.at(-100.0, 0, -109.0))
	_paifang(Kit.at(-109.0, 0, -60.0, PI / 2))
	_arch(Kit.at(-109.0, 0, 20.0, PI / 2), "RED LIGHT", Color("ff2f5e"))
	for e in [["H", -20.0, -109.0, 0.0], ["H", 20.0, -109.0, 0.0], ["G", 109.0, -60.0, -PI / 2], ["S", 109.0, 20.0, -PI / 2], ["Q", 20.0, 109.0, PI], ["Q", 60.0, 109.0, PI], ["K", -20.0, 109.0, PI], ["K", -60.0, 109.0, PI], ["K", -100.0, 109.0, PI]]:
		_gantry(Kit.at(e[1], 0, e[2], e[3]), LIST[e[0]].n, Color(LIST[e[0]].c).lerp(Color.WHITE, 0.3))

## `f` is centred on the road, x across it, z towards the core.
func _gantry(f: Transform3D, word: String, c: Color) -> void:
	for s in [-1.0, 1.0]:
		var p := f * Vector3(s * 5.5, 0, 0)
		kit.box(Vector3(0.5, 9.4, 0.5), kit.rusty, Kit.at(p.x, 4.7, p.z), Kit.STRUCTURE)
		_solid(p.x, p.z, 0.6, 0.6, 9.0)
	for y in [7.4, 9.2]:
		kit.box(Vector3(11.6, 0.2, 0.3), kit.steel, f.translated_local(Vector3(0, y, 0)), Kit.STRUCTURE)
	kit.box(Vector3(10.4, 1.7, 0.25), kit.dark, f.translated_local(Vector3(0, 8.3, 0)), Kit.STRUCTURE)
	kit.text(word, minf(1.1, 8.6 / (word.length() * 0.62)), kit.glow(c, 2.2), f.translated_local(Vector3(0, 8.3, 0.16)))
	kit.text(LIST.C.n, minf(1.0, 8.6 / (LIST.C.n.length() * 0.62)), kit.glow(Color("a89cff"), 2.0), f * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 8.3, -0.16)))
	kit.box(Vector3(10.4, 0.07, 0.07), kit.glow(c, 2.4), f.translated_local(Vector3(0, 7.55, 0.2)), Kit.GLOW)

## A wall around everything but the harbour: nobody leaves without a permit.
func _edge() -> void:
	for side in 3:
		var b := Basis(Vector3.UP, [0.0, PI / 2, -PI / 2][side])
		var f := Transform3D(b, -b.z * 187.5)
		for k in 24:
			var lx := -184.0 + k * 16.0
			kit.box(Vector3(15.7, 15.0, 1.6), kit.concrete, f.translated_local(Vector3(lx, 7.5, -0.8)), Kit.STRUCTURE)
			kit.box(Vector3(1.6, 17.5, 2.6), kit.dark, f.translated_local(Vector3(lx + 8.0, 8.75, -0.6)), Kit.STRUCTURE)
			kit.box(Vector3(15.7, 0.5, 2.2), kit.rusty, f.translated_local(Vector3(lx, 15.2, -0.8)), Kit.STRUCTURE)
			kit.put(M.sphere(0.35), kit.glow(Color("ff2030"), 6), f.translated_local(Vector3(lx + 8.0, 17.8, -0.6)), Kit.GLOW)
			if k % 3 == 1:
				kit.box(Vector3(9.0, 1.6, 0.1), kit.yellow, f.translated_local(Vector3(lx, 2.2, 0.05)))
				kit.text("NO EXIT WITHOUT PERMIT" if k % 2 else "SECTOR 9", 0.62, kit.paper, f.translated_local(Vector3(lx, 4.2, 0.08)), Kit.GLOW)
			elif k % 3 == 2:
				kit.graffiti(f.translated_local(Vector3(lx, 0.4, 0.02)).scaled_local(Vector3(2, 2, 1)))
