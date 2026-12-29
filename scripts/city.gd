extends Node3D
## The city: buildings, venues, streets, plaza and props. Same layout as the web version.
## city_kit.gd holds the props and merges them; this file decides what goes where.

const M = preload("res://scripts/mesh_lib.gd")
const Kit = preload("res://scripts/city_kit.gd")
const Districts = preload("res://scripts/districts.gd")
const Vending = preload("res://scripts/vending.gd")
const Business = preload("res://scripts/business.gd")
const Fronts = preload("res://scripts/fronts.gd")
const BUILDING = preload("res://shaders/building.gdshader")
const GROUND = preload("res://shaders/ground.gdshader")
const HOLO = preload("res://shaders/hologram.gdshader")
const FRONT = preload("res://shaders/shopfront.gdshader")

const NEON := [Color("35f2e0"), Color("ff3d8b"), Color("ffc04d"), Color("8d7bff")]
const WALLS := [Color("76707c"), Color("5f6b76"), Color("83685f"), Color("565b66"), Color("88805f"), Color("675f78")]
## Kinds of building; the numbers match building.gdshader.
enum {FLATS, GLASS, TENEMENT, INDUSTRY, BLANK, FARM}
## Window size in metres per kind, also as in the shader, so balconies line up with windows.
const CELLS := [Vector2(2.1, 3.0), Vector2(1.7, 3.0), Vector2(1.6, 2.5), Vector2(3.2, 4.0), Vector2(2.4, 2.7), Vector2(1.7, 3.0)]
## Silhouettes, and the kinds of rooms found inside each.
const SHAPES := {
	"slab": ["store", "laundry", "flat"], "crammed": ["pawn", "bar", "arcade"], "glass": ["lobby", "servers", "lobby"],
	"works": ["workshop", "warehouse", "store"], "pods": ["capsules", "capsules", "pharmacy"], "decks": ["workshop", "warehouse", "arcade"],
	"temple": ["shrine", "bar", "shrine"], "farm": ["farm", "store", "farm"], "twins": ["flat", "laundry", "pharmacy"],
	"flared": ["servers", "pharmacy", "lobby"], "silos": ["warehouse", "farm", "workshop"], "octagon": ["bar", "arcade", "pawn"],
}
## Doors in ordinary blocks that always lead to the same place. This one faces the Last Machine.
const LED := {"-3_-2_2": "order", "-4_1_1": "bones"}
const ROOM_SIGNS := {
	"store": ["MINIMART", "QUICK 9", "ALL NIGHT"], "laundry": ["WASH", "SUDS"], "flat": ["BLOCK 7", "BLOCK 12", "ROOMS"], "pawn": ["PAWN", "CASH NOW"],
	"bar": ["LAST CALL", "THE DRIP", "RUST BAR"], "arcade": ["ARCADE", "HI-SCORE"], "lobby": ["ZENTEK", "ORBIS", "HALCYON"], "servers": ["COLDCORE", "HOSTING"],
	"workshop": ["FIXIT", "GARAGE"], "warehouse": ["DEPOT 4", "STORAGE", "FREIGHT"], "capsules": ["SLEEP BOX", "CAPSULES"], "pharmacy": ["PHARMA", "MEDS"],
	"shrine": ["SHRINE", "INCENSE"], "farm": ["GREENS", "HYDRO"],
	"lounge": ["ROUGE", "SCARLET", "MOONLIGHT"], "hotel": ["HOTEL HEART", "HOTEL AMOUR", "HOTEL LUNA"], "karaoke": ["KARAOKE", "SING SING"],
	"shack": ["NO. 14", "NO. 9B", "NO. 31"], "revue": ["VELVET CIRCUIT"], "order": ["THE LAST ORDER"], "bones": ["LOADED DIE"],
}
# advertising on walls that face a crossing: [block, tower side (x, z), wall side, picture, words]
const ADS := [
	[Vector2i(-2, 0), Vector2(1, 1), 1, 0, "REPORT\nYOUR\nNEIGHBOUR"], [Vector2i(-2, -1), Vector2(1, 1), 1, 3, "SYNTH\nCOLA"],
	[Vector2i(2, 0), Vector2(-1, 1), 3, 3, "CHROME\nDREAMS"], [Vector2i(2, 1), Vector2(-1, -1), 3, 0, "SLEEP\nIS THEFT"],
	[Vector2i(1, -2), Vector2(-1, 1), 0, 2, "LUMINA\nNOVA"], [Vector2i(-1, -2), Vector2(1, 1), 0, 1, "DEBT IS LOYALTY"],
	[Vector2i(-1, 2), Vector2(1, -1), 2, 2, "SLEEP LESS"], [Vector2i(1, 2), Vector2(-1, -1), 2, 1, "SELL A KIDNEY"],
	[Vector2i(0, 2), Vector2(-1, -1), 2, 0, "YOU ARE\nSEEN"], [Vector2i(2, -1), Vector2(-1, -1), 3, 2, "HELIX LIFE"],
]
## The venues: one to a district, and only the ripperdoc in the core. Until build 15 all of them stood in the core.
const PLACES := {
	"home": {"n": "HOME POD", "c": "35f2e0", "b": Vector2i(0, 4), "h": 22.0},
	"noodle": {"n": "NOODLES 24/7", "c": "ffc04d", "b": Vector2i(-2, -3), "h": 11.0},
	"corp": {"n": "HELIX CORP", "c": "7fd4ff", "b": Vector2i(-1, -3), "h": 48.0},
	"club": {"n": "AFTERGLOW", "c": "ff3d8b", "b": Vector2i(-3, 1), "h": 16.0},
	"ripper": {"n": "RIPPERDOC", "c": "8d7bff", "b": Vector2i(1, -1), "h": 14.0},
	"den": {"n": "DATA DEN", "c": "5dff8a", "b": Vector2i(-2, 3), "h": 13.0},
	"courier": {"n": "DASH COURIERS", "c": "ff8a3d", "b": Vector2i(2, 3), "h": 12.0},
	"gym": {"n": "IRON GRID GYM", "c": "ff5b5b", "b": Vector2i(3, 2), "h": 15.0},
	"loft": {"n": "SKYLINE LOFT", "c": "ffe27a", "b": Vector2i(3, -1), "h": 58.0},
}

## Blocks of the core that held a venue until build 15, and how high the houses there may be. The title screen looks
## over the low ones.
const VACATED := {Vector2i(0, 1): 17.0, Vector2i(1, 0): 13.0, Vector2i(-1, 0): 16.0, Vector2i(-1, -1): 13.0, Vector2i(1, 1): 12.0,
	Vector2i(-1, 1): 14.0, Vector2i(0, -1): 44.0, Vector2i(0, -2): 54.0}
## Where the dice stood in build 15 once the venues were built. The rest of the city is thrown from there, so every
## street and door that did not have to move is where it was: saves name doors, and players know their way.
const DICE := 372871863056683825

## The venue ring the player stands at, drawn larger.
var near_ring := ""
## Doors of buildings that are not venues: id -> {pos, out, room, sign, color, seed}.
var doors := {}
## The look of the district being built; districts.gd changes these. The defaults are the core.
var neon: Array = NEON
var walls: Array = WALLS
var tall := 1.0
var glow_up := 1.0
var tidy := false
var shape_set: Array = []
var room_set: Array = []
var lantern_share := 0.3
## Where people stand and talk, away from the core: {pos, n, night}.
var hangouts: Array = []
## Every vending machine: {kind: "food" or "drink", at: a frame on it, pos: where the customer stands}.
var vendors: Array = []
## The FOR SALE and OPEN signs of every business, by kind (fronts.gd).
var notices := {}
var _around := {}
var _districts: Districts
var _deck: Array[String] = []
var _dealt := {}
var solids: Array[AABB] = []
var rings := {}
var font: Font
var holo: MeshInstance3D
var halos: Array[MeshInstance3D] = []
var _rng := RandomNumberGenerator.new()
var _grime: NoiseTexture2D
var _normal: NoiseTexture2D
var _soft: NoiseTexture2D
var _wall_mat: ShaderMaterial
var _front_mat: ShaderMaterial
var _kerb_mat: ShaderMaterial
var _ramp_mesh: Mesh
var _beams: Array[MeshInstance3D] = []
var _door_mesh := QuadMesh.new()
var _beam_feet: Array[Vector3] = []
var kit: Kit

## Every door of the city that was built last, for parcels: they are asked for without a city at hand.
static var _addresses := {}

## Also takes "@" and the letter of a district, for the drop-off spot there, and "#" and the id of any other door.
static func door(key: String) -> Vector3:
	if key.begins_with("@"):
		return Districts.sight(key.substr(1))
	if key.begins_with("#"):
		return _addresses[key.substr(1)].pos
	var b: Vector2i = PLACES[key].b
	return Vector3(b.x * 40.0, 0.0, b.y * 40.0 + 7.0)

static func place_name(key: String) -> String:
	if key.begins_with("#"):
		var d: Dictionary = _addresses[key.substr(1)]
		return "%s, %s" % [d.sign, Districts.LIST[Districts.of(d.pos)].n.capitalize()]
	return Districts.LIST[key.substr(1)].n.capitalize() if key.begins_with("@") else PLACES[key].n

## Whether a parcel can go there. A save may name a door that a later version of the city no longer has.
static func is_address(key: String) -> bool:
	return Districts.LIST.has(key.substr(1)) if key.begins_with("@") else (_addresses.has(key.substr(1)) if key.begins_with("#") else PLACES.has(key))

func blocked(x: float, z: float, r: float) -> bool:
	if absf(x) > Districts.EDGE or absf(z) > Districts.EDGE:
		return true
	var here := around(Vector3(x, 0, z))
	for list in [here.solids, here.blockers]:
		for b in list:
			if x > b.position.x - r and x < b.end.x + r and z > b.position.z - r and z < b.end.z + r:
				return true
	return false

## Boxes within about NEAR metres of a point, so that nothing has to look through the whole city:
## {solids, blockers, overhead}.
const SQUARE := 20.0
const NEAR := 28.0
const NOTHING := {"solids": [], "blockers": [], "overhead": []}

func around(p: Vector3) -> Dictionary:
	return _around.get(Vector2i(floori(p.x / SQUARE), floori(p.z / SQUARE)), NOTHING)

func _sort_boxes() -> void:
	_around.clear()
	for e in [["solids", solids], ["blockers", kit.blockers], ["overhead", kit.overhead]]:
		for b in e[1]:
			for i in range(floori((b.position.x - NEAR) / SQUARE), floori((b.end.x + NEAR) / SQUARE) + 1):
				for j in range(floori((b.position.z - NEAR) / SQUARE), floori((b.end.z + NEAR) / SQUARE) + 1):
					var at := Vector2i(i, j)
					if not _around.has(at):
						_around[at] = {"solids": [], "blockers": [], "overhead": []}
					_around[at][e[0]].append(b)

## 0 in the open, 1 between two close walls. Sound uses it for echo.
func enclosure(p: Vector3) -> float:
	var walls := [9.0, 9.0, 9.0, 9.0] # clear metres to +x, -x, +z, -z
	for b in around(p).solids:
		if b.size.x < 2.0 or b.size.z < 2.0:
			continue
		if p.z > b.position.z and p.z < b.end.z:
			if b.position.x >= p.x:
				walls[0] = minf(walls[0], b.position.x - p.x)
			elif b.end.x <= p.x:
				walls[1] = minf(walls[1], p.x - b.end.x)
		if p.x > b.position.x and p.x < b.end.x:
			if b.position.z >= p.z:
				walls[2] = minf(walls[2], b.position.z - p.z)
			elif b.end.z <= p.z:
				walls[3] = minf(walls[3], p.z - b.end.z)
	var gap: float = minf(walls[0] + walls[1], walls[2] + walls[3])
	return clampf((12.0 - gap) / 8.0, 0.0, 1.0)

## True when a building stands between two points at head height.
func walled_off(a: Vector3, b: Vector3) -> bool:
	for s in solids:
		if s.size.x > 2.0 and s.intersects_segment(a + Vector3.UP * 2.0, b + Vector3.UP * 2.0) != null:
			return true
	return false

func on_pavement(p: Vector3) -> bool:
	return Districts.shut(p.x, p.z) or absf(p.x - roundf(p.x / 40.0) * 40.0) < 15.6 and absf(p.z - roundf(p.z / 40.0) * 40.0) < 15.6

## The nearest place to stand. Saves can hold a spot that a newer city has built on.
func free_spot(p: Vector3) -> Vector3:
	for ring in 40:
		for k in 16:
			var a := TAU * k / 16.0
			var q := p + Vector3(cos(a), 0, sin(a)) * ring * 0.5
			if not blocked(q.x, q.z, 0.75):
				return q
	return p

func build() -> void:
	_addresses = doors
	_rng.seed = 7
	_grime = _noise(0.03, false)
	_normal = _noise(0.09, true)
	_wall_mat = _facade_mat(BUILDING)
	_front_mat = _facade_mat(FRONT)
	_door_mesh.size = Vector2(3.7, 3.2)
	kit = Kit.new(self, font, _grime, _rng)
	kit.soft = true
	_build_ground()
	_rng.state = DICE
	var used := {Vector2i(0, 0): true, PLACES.ripper.b: true}
	used.merge(VACATED)
	for i in range(-2, 3):
		for j in range(-2, 3):
			if used.has(Vector2i(i, j)):
				continue
			_block(i, j)
	_build_skyline()
	_build_plaza()
	_build_street_props()
	_build_overhead()
	_districts = Districts.new(self)
	_districts.build()
	# what changed in build 16 comes last and has dice of its own
	for key in PLACES:
		_rng.seed = hash(key)
		_districts.dress_as(Districts.letter(PLACES[key].b.x, PLACES[key].b.y))
		_build_venue(key)
	_districts.dress_as("C")
	for b in VACATED:
		_rng.seed = hash(b)
		_vacated(b, VACATED[b])
	Vending.new(self).build()
	Fronts.new(self).build()
	kit.flush()
	_sort_boxes()

func _noise(freq: float, normal: bool) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.frequency = freq
	n.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = n
	t.generate_mipmaps = true
	t.as_normal_map = normal
	t.bump_strength = 4.0
	return t

func _ground_mat(color: Color, paving: float, paint: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GROUND
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("paving", paving)
	m.set_shader_parameter("road_paint", paint)
	if _soft == null:
		_soft = _noise(0.012, false)
	m.set_shader_parameter("noise", _soft)
	m.set_shader_parameter("grain_normal", _normal)
	return m

func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(1100, 736)
	M.add(self, plane, _ground_mat(Color("201f24"), 0, 1), Vector3(0, 0, -182)) # ends at the quay
	var walk := _ground_mat(Color("3b383f"), 1, 0)
	for i in range(-2, 3):
		for j in range(-2, 3):
			var at := Vector3(i * 40, 0, j * 40)
			pave(i, j, walk)
			# what is left of the kerb lights: some stretches work, most do not
			var tube := kit.glow([Color("ff8a2a"), Color("2fb7b0"), Color("d0336a")][absi(i + j * 2) % 3], 1.5)
			for side in 4:
				var f := Transform3D(Basis(Vector3.UP, side * PI / 2), at)
				for k in 6:
					if _rng.randf() < 0.2:
						kit.box(Vector3(3.4, 0.045, 0.05), tube, f.translated_local(Vector3((k - 2.5) * 3.75, 0.1, 15.72)), Kit.GLOW)

## The pavement of one block: slabs, a kerb with a rounded nose, and ramps where people cross.
func pave(i: int, j: int, mat: Material) -> void:
	var at := Vector3(i * 40, 0, j * 40)
	var closed := Districts.closed(i, j)
	M.add(self, M.prism(M.outline(31, 31, 4), 0.2, true, 0.06), mat, at).set_instance_shader_parameter("closed", closed)
	if _kerb_mat == null:
		_kerb_mat = _ground_mat(Color("5c5960"), 2, 0)
	M.add(self, M.kerb(closed), _kerb_mat, at)
	for side in 4: # east, south, west, north
		if closed[side] > 0.5:
			continue
		var f := Transform3D(Basis(Vector3.UP, PI / 2 - side * PI / 2), at)
		for s in [-1.0, 1.0]:
			kit.put(_ramp(), kit.steel, f.translated_local(Vector3(s * 11.1, 0, 15.66)))

## A small steel ramp up the kerb.
func _ramp() -> Mesh:
	if _ramp_mesh == null:
		_ramp_mesh = M.swept(PackedVector2Array([Vector2(-1.0, 0), Vector2(1.0, 0)]), PackedVector2Array([Vector2.DOWN, Vector2.DOWN]),
			[Vector2(-0.52, 0.0), Vector2(-0.5, 0.022), Vector2(-0.4, 0.06), Vector2(-0.2, 0.14), Vector2(-0.05, 0.196), Vector2(0.05, 0.215), Vector2(0.2, 0.218), Vector2(0.24, 0.2)])
	return _ramp_mesh

func _ring_strip(w: float, d: float, r: float, h: float, pos: Vector3, mat: Dictionary) -> void:
	kit.put(M.prism(M.outline(w, d, r, 4), h, true, 0.0, true), mat, Transform3D(Basis(), pos), Kit.GLOW)

func _facade_mat(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("noise", _grime)
	m.set_shader_parameter("grain_normal", _normal)
	return m

## A wall volume. What the shader needs to know about this building goes in instance uniforms.
func _wall(pos: Vector3, w: float, d: float, r: float, h: float, mat: Material, kind: int, color: Color, accent: Color, lit: float, round_ := false) -> MeshInstance3D:
	var mi := M.add(self, M.prism(M.outline(w, d, r, 8 if round_ or r > 1.0 else 3), h, false), mat, pos)
	mi.set_instance_shader_parameter("dims", Vector4(pos.x, pos.z, w, d))
	mi.set_instance_shader_parameter("look", Vector4(kind, _rng.randf_range(1, 9), lit, 1.0 if round_ else 0.0))
	mi.set_instance_shader_parameter("wall_color", color)
	mi.set_instance_shader_parameter("accent", accent)
	return mi

## Frame on one side of a building: x along the wall, y up, z out. Sides: 0 south, 1 east, 2 north, 3 west.
func _side(x: float, z: float, w: float, d: float, side: int) -> Transform3D:
	var b := Basis(Vector3.UP, side * PI / 2)
	return Transform3D(b, Vector3(x, 0, z) + b.z * (d if side % 2 == 0 else w) * 0.5)

func _block(i: int, j: int) -> void:
	var cx := i * 40.0
	var cz := j * 40.0
	var towers := []
	for o in [Vector2(-7.5, -7.5), Vector2(7.5, -7.5), Vector2(-7.5, 7.5), Vector2(7.5, 7.5)]:
		var carries_ad := ADS.any(func(a): return a[0] == Vector2i(i, j) and a[1] == o.sign())
		var shape := _next_shape(carries_ad)
		var t := {"x": cx + o.x, "z": cz + o.y, "w": _rng.randf_range(10, 12), "d": _rng.randf_range(10, 12), "o": o, "shape": shape,
			"id": "%d_%d_%d" % [i, j, towers.size()], "bare": false}
		if carries_ad:
			t.w = 12.0
			t.d = 12.0
		towers.append(t)
		_building(t)
	_alley(cx, cz, towers)

## Ordinary houses where a venue was.
func _vacated(b: Vector2i, top: float) -> void:
	var towers := []
	var tall_ones := top > 30.0
	for o in [Vector2(-7.5, -7.5), Vector2(7.5, -7.5), Vector2(-7.5, 7.5), Vector2(7.5, 7.5)]:
		var shapes := ["glass", "flared", "slab", "octagon"] if tall_ones else ["crammed", "works", "slab", "octagon"]
		var t := {"x": b.x * 40.0 + o.x, "z": b.y * 40.0 + o.y, "w": _rng.randf_range(10.5, 12.0), "d": _rng.randf_range(10.5, 12.0), "o": o,
			"shape": shapes[(towers.size() + absi(b.x * 2 + b.y)) % 4], "id": "%d_%d_%d" % [b.x, b.y, towers.size()], "bare": false, "h": top * _rng.randf_range(0.72, 1.0)}
		if Districts.shut(b.x * 40.0 + o.x, b.y * 40.0 + signf(o.y) * 20.0): # a house stands in that street
			t.door_to = 1 if o.x > 0 else 3
		elif Districts.shut(b.x * 40.0 + signf(o.x) * 20.0, b.y * 40.0 + o.y):
			t.door_to = 0 if o.y > 0 else 2
		towers.append(t)
		_building(t)
	_alley(b.x * 40.0, b.y * 40.0, towers)

## Deals the cards of a district block without building it, because a venue stands there now.
func skip_block() -> void:
	for n in 4:
		var nth: int = _dealt.get(room_set, 0)
		_dealt[shape_set] = _dealt.get(shape_set, 0) + 1
		_dealt[room_set] = nth + 1
		var room: String = room_set[nth % room_set.size()]
		_dealt["@" + room] = _dealt.get("@" + room, 0) + 1

## Deals shapes like cards, so all of them turn up and neighbours differ.
func _next_shape(plain: bool) -> String:
	if shape_set:
		var nth: int = _dealt.get(shape_set, 0)
		_dealt[shape_set] = nth + 1
		return shape_set[nth % shape_set.size()]
	if _deck.size() < 6:
		var fresh: Array[String] = []
		for k in SHAPES:
			fresh.append(k)
			if k in ["slab", "crammed", "glass", "works"]:
				fresh.append(k)
		for k in range(fresh.size() - 1, 0, -1):
			var r := _rng.randi_range(0, k)
			var swap := fresh[k]
			fresh[k] = fresh[r]
			fresh[r] = swap
		_deck.append_array(fresh)
	for k in _deck.size():
		if not plain or _deck[k] in ["slab", "crammed", "works"]:
			return _deck.pop_at(k)
	return "slab"

func _building(t: Dictionary) -> void:
	var x: float = t.x
	var z: float = t.z
	var w: float = t.w
	var d: float = t.d
	var shape: String = t.shape
	var c: Color = neon[_rng.randi_range(0, 3)]
	var kind: int = {"slab": FLATS, "crammed": TENEMENT, "glass": GLASS, "works": INDUSTRY, "pods": BLANK, "decks": INDUSTRY, "temple": TENEMENT,
		"farm": FARM, "twins": FLATS, "flared": GLASS, "silos": INDUSTRY, "octagon": TENEMENT}[shape]
	var h: float = {"slab": _rng.randf_range(16, 34), "crammed": _rng.randf_range(18, 32), "glass": _rng.randf_range(32, 62), "works": _rng.randf_range(12, 22),
		"pods": _rng.randf_range(20, 34), "decks": 4.4 + 3.6 * _rng.randi_range(4, 6), "temple": _rng.randf_range(24, 36), "farm": _rng.randf_range(20, 34),
		"twins": _rng.randf_range(30, 46), "flared": _rng.randf_range(26, 40), "silos": 10.0, "octagon": _rng.randf_range(22, 40)}[shape]
	for a in ADS:
		if absf(a[0].x * 40.0 + a[1].x * 7.5 - x) < 0.1 and absf(a[0].y * 40.0 + a[1].y * 7.5 - z) < 0.1:
			h = maxf(h, 24.0)
	h *= tall if shape != "decks" else 1.0
	h = t.get("h", h)
	var wall: Color = walls[_rng.randi_range(0, 5)] if not kind in [GLASS, FARM] else Color("3a404b")
	var round_ := shape == "glass" and _rng.randf() < 0.35
	if round_:
		w = minf(w, d)
		d = w
	t.w = w
	t.d = d
	t.h = h
	t.kind = kind
	t.y = h
	solids.append(AABB(Vector3(x - w * 0.5, 0, z - d * 0.5), Vector3(w, h, d)))
	var look := {"kind": kind, "wall": wall, "accent": c, "lit": minf(0.95, [0.34, 0.4, 0.46, 0.25, 0.0, 0.9][kind] * glow_up), "round": round_}
	var place := Vector3(x, 0, z)
	var r := w * 0.5 - 0.01 if round_ else ([0.5, 1.6, 0.3, 0.35, 0.3, 0.8][kind] as float)
	match shape:
		"pods":
			_pod_tower(t, look)
		"decks":
			_deck_tower(t, look)
		"temple":
			_temple(t, look)
		"twins":
			_twins(t, look)
		"silos":
			_silos(t, look)
		"flared":
			# wider with every step, as if the ground floor were not worth having
			var y := 0.0
			for n in 3:
				var s := 0.86 + n * 0.12
				_volume(place + Vector3(0, y, 0), w * s, d * s, 0.6, h / 3.0, look, n < 2)
				y += h / 3.0
			t.y = h / 3.0
			t.bare = true
			_roof_top(t, w * 1.1, d * 1.1, h)
		"octagon":
			var cut := 2.6
			var pts := M.outline(w, d, cut, 1)
			var mi := M.add(self, M.prism(pts, h, false, 0.0, false, true), _wall_mat, place)
			_tell(mi, place, w, d, look)
			mi.set_instance_shader_parameter("dims", Vector4(x, z, w - cut * 2.0, d - cut * 2.0))
			for yy in [h * 0.45, h]:
				kit.put(M.prism(M.outline(w + 0.7, d + 0.7, cut + 0.2, 1), 0.7, true, 0.1, true, true), kit.concrete, Transform3D(Basis(), place + Vector3(0, yy - 0.1, 0)), Kit.STRUCTURE)
			_ring_strip(w + 0.8, d + 0.8, cut, 0.1, place + Vector3(0, h * 0.45 + 0.6, 0), kit.glow(c, 1.8))
			t.bare = true
			_roof_top(t, w - 1.0, d - 1.0, h)
		_:
			# plain blocks, and tall ones that step back towards the top
			var tiers := [[1.0, 1.0]]
			if h > 42.0:
				tiers = [[1.0, 0.6], [0.8, 0.28], [0.56, 0.12]]
			elif h > 26.0 and not round_:
				tiers = [[1.0, 0.74], [0.8, 0.26]]
			var y := 0.0
			for n in tiers.size():
				var s: float = tiers[n][0]
				_volume(place + Vector3(0, y, 0), w * s, d * s, minf(r, w * s * 0.5 - 0.01), h * tiers[n][1], look, false)
				y += h * tiers[n][1]
			t.y = h * tiers[0][1]
			var last: float = tiers[-1][0]
			_roof_top(t, w * last, d * last, h)
			if shape == "farm":
				_greenhouse(place + Vector3(0, h + 0.6, 0), w * last - 1.6, d * last - 1.6)
	if not shape in ["decks", "silos", "twins", "pods", "flared", "temple"]:
		kit.hide_behind(Vector3(x, t.y * 0.5, z), Vector3(w, t.y, d) * (Vector3(0.7, 1, 0.7) if round_ or shape == "octagon" else Vector3.ONE))

	# street level, with the way in on one of the two sides that face a road
	t.plan = _plan_bays(w + 0.25, d + 0.25)
	t.door_side = (0 if t.o.y > 0 else 2) if _rng.randf() < 0.5 else (1 if t.o.x > 0 else 3)
	t.door_side = t.get("door_to", t.door_side)
	var bays: int = t.plan[t.door_side].size()
	t.door_bay = bays / 2
	t.plan[t.door_side][t.door_bay] = 3
	_wall(place, w + 0.25, d + 0.25, r + 0.12, 4.2, _front_mat, kind, wall, c, look.lit, round_).set_instance_shader_parameter("bay_plan", _pack(t.plan))
	kit.put(M.prism(M.outline(w + 0.7, d + 0.7, r + 0.35, 4), 0.3, true, 0.06, true), kit.concrete, Transform3D(Basis(), Vector3(x, 4.1, z)), Kit.STRUCTURE)
	_way_in(t, 0.0 if round_ else (t.door_bay + 0.5 - bays * 0.5) * 2.9, c)
	if round_:
		return
	for side in 4:
		_dress(t, side, c)

## One wall volume with a ledge on top.
func _volume(pos: Vector3, w: float, d: float, r: float, h: float, look: Dictionary, base: bool) -> void:
	_wall(pos, w, d, r, h, _wall_mat, look.kind, look.wall, look.accent, look.lit, look.round)
	if base or pos.y > 5.0:
		kit.put(M.prism(M.outline(w, d, r, 4), 0.25, true, 0.0, true), kit.dark, Transform3D(Basis(), pos), Kit.STRUCTURE)
	var trim: Dictionary = kit.concrete if look.kind != GLASS and look.kind != FARM else kit.dark
	kit.put(M.prism(M.outline(w + 0.4, d + 0.4, r + 0.2, 4), 0.75, true, 0.12, true), trim, Transform3D(Basis(), pos + Vector3(0, h - 0.1, 0)), Kit.STRUCTURE)
	if look.kind == GLASS or look.kind == FARM:
		_ring_strip(w + 0.5, d + 0.5, r + 0.25, 0.1, pos + Vector3(0, h, 0), kit.glow(look.accent, 1.8))

func _tell(mi: MeshInstance3D, pos: Vector3, w: float, d: float, look: Dictionary) -> void:
	mi.set_instance_shader_parameter("dims", Vector4(pos.x, pos.z, w, d))
	mi.set_instance_shader_parameter("look", Vector4(look.kind, _rng.randf_range(1, 9), look.lit, 1.0 if look.round else 0.0))
	mi.set_instance_shader_parameter("wall_color", look.wall)
	mi.set_instance_shader_parameter("accent", look.accent)

func _roof_top(t: Dictionary, w: float, d: float, y: float) -> void:
	kit.roof(t.x, t.z, w, d, y + 0.65, t.kind if t.kind < 4 else GLASS)

## A concrete core with prefabricated sleeping pods bolted on, some of them missing.
func _pod_tower(t: Dictionary, look: Dictionary) -> void:
	var place := Vector3(t.x, 0, t.z)
	var h: float = t.h
	_volume(place, t.w * 0.72, t.d * 0.72, 0.3, h, look, false)
	kit.put(M.prism(M.outline(t.w, t.d, 0.3, 4), 0.5, true, 0.05), kit.concrete, Transform3D(Basis(), place + Vector3(0, 4.1, 0)), Kit.STRUCTURE)
	var shell := M.rounded_box(2.35, 2.35, 1.9, 0.18, 0.12)
	for side in 4:
		var f := _side(t.x, t.z, t.w * 0.72, t.d * 0.72, side)
		var across := int(t.w * 0.72 / 2.5)
		var y := 5.2
		while y < h - 2.8:
			for k in across:
				if _rng.randf() < 0.16:
					continue
				var jut := _rng.randf_range(0.7, 1.15)
				var p := f.translated_local(Vector3((k + 0.5 - across * 0.5) * 2.5, y, jut))
				kit.put(shell, [kit.concrete, kit.concrete, kit.rusty, kit.steel][_rng.randi_range(0, 3)], p, Kit.STRUCTURE)
				var eye := p * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.2, 0.93))
				kit.put(M.cylinder(0.72, 0.72, 0.1, 16), kit.dark, eye, Kit.STRUCTURE)
				var on := _rng.randf() < 0.5
				kit.put(M.cylinder(0.56, 0.56, 0.12, 16), kit.glow(kit.pick([Color("ffb060"), Color("9fd8ff"), Color("ff8a50")]), 0.9) if on else kit.glass, eye, Kit.GLOW if on else Kit.STRUCTURE)
			y += 2.65
	t.y = 4.5
	t.bare = true
	_roof_top(t, t.w * 0.72, t.d * 0.72, h)

## Open parking decks with wrecks and squatters' lights.
func _deck_tower(t: Dictionary, look: Dictionary) -> void:
	var w: float = t.w
	var d: float = t.d
	var levels := int((t.h - 4.4) / 3.6)
	_volume(Vector3(t.x + w * 0.22, 0, t.z - d * 0.2), w * 0.34, d * 0.4, 0.3, t.h, {"kind": BLANK, "wall": look.wall, "accent": look.accent, "lit": 0.0, "round": false}, false)
	for n in levels + 1:
		var y := 4.4 + n * 3.6
		kit.box(Vector3(w, 0.45, d), kit.concrete, Kit.at(t.x, y, t.z), Kit.STRUCTURE)
		for side in 4:
			var f := _side(t.x, t.z, w, d, side)
			var long := w if side % 2 == 0 else d
			kit.box(Vector3(long, 1.0, 0.18), kit.concrete if n % 2 else kit.rusty, f.translated_local(Vector3(0, y + 0.6, -0.1)), Kit.STRUCTURE)
			if n < levels:
				for k in 3:
					kit.box(Vector3(0.5, 3.4, 0.5), kit.concrete, f.translated_local(Vector3((k - 1) * (long * 0.5 - 0.4), y + 1.9, -0.45)), Kit.STRUCTURE)
		if n == levels:
			break
		var lamp := [Color("ffb060"), Color("7fe0c0"), Color("ff5a70")][_rng.randi_range(0, 2)] as Color
		for k in 2:
			kit.box(Vector3(w * 0.6, 0.06, 0.12), kit.glow(lamp, 2.2 if _rng.randf() < 0.75 else 0.15), Kit.at(t.x, y + 3.3, t.z + (k - 0.5) * d * 0.5), Kit.GLOW)
		for k in 2: # what is left of a car
			if _rng.randf() < 0.7:
				var car := Kit.at(t.x + (k - 0.5) * w * 0.5, y + 0.25, t.z + d * 0.22, _rng.randf_range(-0.15, 0.15))
				var paint: Dictionary = kit.pick([kit.rusty, kit.green, kit.tarp, kit.steel])
				kit.put(M.rounded_box(1.9, 0.75, 4.0, 0.4, 0.15), paint, car.translated_local(Vector3(0, 0.2, 0)), Kit.DETAIL)
				kit.put(M.rounded_box(1.6, 0.65, 2.0, 0.35, 0.2), kit.glass, car.translated_local(Vector3(0, 0.9, -0.2)), Kit.DETAIL)
	t.y = 4.5
	t.bare = true

## Stacked tenement floors under heavy tiled roofs.
func _temple(t: Dictionary, look: Dictionary) -> void:
	var tiers := 4
	var y := 0.0
	var tile := kit.worn(Color("5a2430") if _rng.randf() < 0.5 else Color("234a4a"), 0.35, 0.1, 0.1)
	for n in tiers:
		var s := 1.0 - n * 0.15
		var w: float = t.w * s
		var d: float = t.d * s
		var th: float = t.h / tiers
		_wall(Vector3(t.x, y, t.z), w, d, 0.3, th, _wall_mat, TENEMENT, look.wall, look.accent, look.lit)
		y += th
		# hipped roof: a squat four-sided cone turned to line up with the walls
		var eave := 1.5
		var hip := M.cylinder(0.52, 0.7072, 1.0, 4)
		kit.put(hip, tile, Transform3D(Basis.from_scale(Vector3(w + eave * 2.0, 1.5, d + eave * 2.0)) * Basis(Vector3.UP, PI / 4), Vector3(t.x, y + 0.55, t.z)), Kit.STRUCTURE)
		kit.box(Vector3(w + eave * 2.0, 0.16, d + eave * 2.0), kit.rusty, Kit.at(t.x, y - 0.2, t.z), Kit.STRUCTURE)
		for side in 4:
			var f := _side(t.x, t.z, w + eave * 2.0, d + eave * 2.0, side)
			var long := (w if side % 2 == 0 else d) + eave * 2.0
			kit.box(Vector3(long, 0.05, 0.06), kit.glow(look.accent, 1.6), f.translated_local(Vector3(0, y - 0.32, 0.0)), Kit.GLOW)
			for k in 2: # corners kick up, with a lantern under each
				var sx := (k * 2 - 1) * long * 0.5
				kit.bar(f * Vector3(sx * 0.86, y + 0.1, -0.5), f * Vector3(sx * 1.04, y + 0.75, 0.3), 0.11, tile, Kit.STRUCTURE)
			kit.put(M.sphere(0.24), kit.glow(Color("ff5a30"), 1.8), f.translated_local(Vector3(long * 0.5 - 0.2, y - 0.75, -0.2)), Kit.GLOW)
	kit.put(M.cylinder(0.0, 0.5, 3.0, 8), kit.steel, Kit.at(t.x, y + 2.6, t.z), Kit.STRUCTURE)
	kit.put(M.sphere(0.16), kit.glow(Color("ff2030"), 6), Kit.at(t.x, y + 4.2, t.z), Kit.GLOW)
	t.y = t.h / tiers
	t.bare = true

## Two thin slabs on one base, tied together by bridges.
func _twins(t: Dictionary, look: Dictionary) -> void:
	var w: float = t.w
	var d: float = t.d
	_volume(Vector3(t.x, 0, t.z), w, d, 0.4, 8.6, look, false)
	for s in [-1.0, 1.0]:
		var h: float = t.h - 8.6 if s > 0 else (t.h - 8.6) * 0.78
		_volume(Vector3(t.x + s * w * 0.31, 8.6, t.z), w * 0.34, d * 0.94, 0.3, h, look, false)
		kit.put(M.sphere(0.16), kit.glow(Color("ff2030"), 7), Kit.at(t.x + s * w * 0.31, 8.6 + h + 4.2, t.z), Kit.GLOW)
		kit.bar(Vector3(t.x + s * w * 0.31, 8.6 + h, t.z), Vector3(t.x + s * w * 0.31, 8.6 + h + 4.2, t.z), 0.06, kit.steel)
	var y := 14.0
	while y < t.h * 0.78 - 2.0:
		var bz := _rng.randf_range(-0.3, 0.3) * d
		kit.box(Vector3(w * 0.32, 2.4, 2.0), kit.dark, Kit.at(t.x, y, t.z + bz), Kit.STRUCTURE)
		for s in [-1.0, 1.0]:
			kit.box(Vector3(w * 0.3, 0.9, 0.05), kit.glow(look.accent, 0.9), Kit.at(t.x, y + 0.2, t.z + bz + s * 1.02), Kit.GLOW)
		y += 7.0
	t.y = 8.6

## Tanks and chimneys on a works building.
func _silos(t: Dictionary, look: Dictionary) -> void:
	var base := 7.0
	_volume(Vector3(t.x, 0, t.z), t.w, t.d, 0.35, base, look, false)
	var spots := [Vector2(-0.24, -0.22), Vector2(0.24, -0.22), Vector2(-0.24, 0.24)]
	for n in 3:
		var p := Vector3(t.x + spots[n].x * t.w, base, t.z + spots[n].y * t.d)
		var h := _rng.randf_range(8, 15)
		var skin: Dictionary = [kit.steel, kit.rusty, kit.concrete][n]
		kit.put(M.cylinder(2.3, 2.3, h, 28), skin, Kit.at(p.x, base + h * 0.5, p.z), Kit.STRUCTURE)
		kit.put(M.cylinder(0.5, 2.35, 1.2, 28), skin, Kit.at(p.x, base + h + 0.6, p.z), Kit.STRUCTURE)
		for k in int(h / 2.5):
			kit.put(M.cylinder(2.38, 2.38, 0.14, 28), kit.dark, Kit.at(p.x, base + 1.0 + k * 2.5, p.z))
		kit.put(M.cylinder(2.4, 2.4, 0.08, 28), kit.glow(look.accent, 1.6), Kit.at(p.x, base + h - 0.6, p.z), Kit.GLOW)
		kit.bar(p + Vector3(0, h * 0.5, 0), Vector3(t.x + t.w * 0.26, base + h * 0.4, t.z + t.d * 0.26), 0.2, kit.pipe, Kit.STRUCTURE, 8)
	var top := Vector3(t.x + t.w * 0.26, base, t.z + t.d * 0.26)
	kit.bar(top, top + Vector3(0, 22, 0), 0.7, kit.rusty, Kit.STRUCTURE, 14)
	kit.put(M.sphere(0.2), kit.glow(Color("ff2030"), 7), Kit.at(top.x + 0.8, base + 21, top.z), Kit.GLOW)
	kit.steam(top + Vector3(0, 21.5, 0), 11.0)
	t.y = base
	t.h = base
	t.bare = true

func _greenhouse(pos: Vector3, w: float, d: float) -> void:
	for k in 5:
		var x := (k / 4.0 - 0.5) * w
		for s in [-1.0, 1.0]:
			kit.bar(pos + Vector3(x, 0, s * d * 0.5), pos + Vector3(x, 2.4, s * d * 0.5), 0.05, kit.steel)
			kit.bar(pos + Vector3(x, 2.4, s * d * 0.5), pos + Vector3(x, 4.0, 0), 0.05, kit.steel)
	for k in 3:
		kit.box(Vector3(w * 0.92, 0.07, 0.1), kit.glow(Color("ff3fc0"), 2.4), Kit.at(pos.x, pos.y + 2.6, pos.z + (k - 1) * d * 0.3), Kit.GLOW)
		kit.box(Vector3(w * 0.9, 0.9, d * 0.16), kit.green, Kit.at(pos.x, pos.y + 0.6, pos.z + (k - 1) * d * 0.3))

## A door the player can use, with a lit sign over it.
func _way_in(t: Dictionary, lx: float, c: Color) -> void:
	var f := _side(t.x, t.z, t.w + 0.25, t.d + 0.25, t.door_side).translated_local(Vector3(lx, 0.0, 0.0))
	var kinds: Array = room_set if room_set else SHAPES[t.shape]
	var deal = room_set if room_set else t.shape
	var nth: int = _dealt.get(deal, 0)
	_dealt[deal] = nth + 1
	var room: String = kinds[nth % kinds.size()]
	var count: int = _dealt.get("@" + room, 0)
	_dealt["@" + room] = count + 1
	var words: Array = ROOM_SIGNS[room]
	var name_: String = words[count % words.size()]
	if LED.has(t.id):
		t.room = LED[t.id]
		if t.room == "bones":
			c = Color("ff4a3a")
	elif Business.behind(t.id):
		t.room = Business.behind(t.id)
		c = Color(Business.LIST[t.room].c)
	if t.has("room"): # a door that always leads to the same place; the others are dealt as if it were not there
		room = t.room
		name_ = Business.LIST[room].n if Business.LIST.has(room) else ROOM_SIGNS[room][0]
	kit.put(M.plate(2.7, 3.72, 0.34, 0.16, 0.05), kit.dark, f.translated_local(Vector3(0, 2.05, -0.07)), Kit.STRUCTURE)
	kit.box(Vector3(2.0, 3.2, 0.1), kit.glass, f.translated_local(Vector3(0, 1.85, 0.26)), Kit.STRUCTURE)
	kit.box(Vector3(0.05, 3.2, 0.06), kit.steel, f.translated_local(Vector3(0, 1.85, 0.32)))
	for s in [-1.0, 1.0]:
		kit.bar(f * Vector3(s * 0.2, 1.2, 0.4), f * Vector3(s * 0.2, 2.2, 0.4), 0.035, kit.steel, Kit.DETAIL, 10)
		for yy in [1.3, 2.1]:
			kit.bar(f * Vector3(s * 0.2, yy, 0.3), f * Vector3(s * 0.2, yy, 0.4), 0.025, kit.steel)
		kit.bar(f * Vector3(s * 1.1, 0.27, 0.3), f * Vector3(s * 1.1, 3.53, 0.3), 0.036, kit.glow(c, 2.0), Kit.GLOW, 10)
	kit.box(Vector3(2.2, 0.35, 0.02), kit.glow(Color("ffc48a"), 1.0), f.translated_local(Vector3(0, 3.2, 0.32)), Kit.GLOW)
	var wide := maxf(2.7, name_.length() * 0.42 + 0.5)
	kit.put(M.plate(wide, 0.85, 0.24, 0.2), kit.dark, f.translated_local(Vector3(0, 4.55, 0.3)), Kit.STRUCTURE)
	kit.text(name_, 0.56, kit.glow(c, 2.2), f.translated_local(Vector3(0, 4.53, 0.57)))
	kit.put(M.rounded_box(2.4, 0.04, 1.2, 0.12, 0.015), kit.dark, f.translated_local(Vector3(0, 0.198, 0.9)), Kit.LITTER)
	for s in [-1.0, 1.0]:
		kit.box(Vector3(2.4, 0.02, 0.06), kit.glow(c, 1.3), f.translated_local(Vector3(0, 0.24, 0.9 + s * 0.6)), Kit.GLOW)
	doors[t.id] = {"pos": f * Vector3(0, 0, 1.15), "out": f.basis.z, "room": room, "shape": t.shape, "sign": name_, "color": c, "seed": _rng.randi_range(1, 99999)}

## What stands behind each street-level bay, per side: 0 shutter, 1 shop, 2 stairwell, 3 bricked up.
func _plan_bays(w: float, d: float) -> Array:
	var plan := []
	for side in 4:
		var row := []
		for k in _bays(w if side % 2 == 0 else d):
			var r := _rng.randf()
			row.append(0 if r < 0.42 else (1 if r < 0.74 else (2 if r < 0.88 else 3)))
		plan.append(row)
	return plan

func _bays(width: float) -> int:
	return clampi(int((width - 0.8) / 2.9), 1, 8)

func _pack(plan: Array) -> Vector4:
	var v := Vector4()
	for side in 4:
		var n := 0
		for k in plan[side].size():
			n += plan[side][k] * int(pow(4, k))
		v[side] = n
	return v

## Everything bolted to one side of a building.
func _dress(t: Dictionary, side: int, c: Color) -> void:
	var kind: int = t.kind
	var wall := _side(t.x, t.z, t.w, t.d, side)
	var low := wall.translated_local(Vector3(0, 0, 0.13)) # the street level stands out a little
	var width: float = t.w if side % 2 == 0 else t.d
	var top: float = t.y - 1.0
	var cell: Vector2 = CELLS[kind]
	var cols := maxi(1, int((width - 1.0) / cell.x))
	var rows := int((top - 4.4) / cell.y)
	var out: Vector3 = wall.basis.z
	var street := out.dot(Vector3(t.o.x, 0, t.o.y)) > 0.0 # faces a road rather than the alley
	var col_x := func(k: int) -> float: return (k + 0.5 - cols * 0.5) * cell.x

	if t.bare:
		rows = 0
	if (kind == FLATS or kind == TENEMENT) and rows > 0:
		for f in range(1, rows + 1):
			kit.box(Vector3(width + 0.1, 0.16, 0.2), kit.concrete, wall.translated_local(Vector3(0, 4.4 + f * cell.y, 0.08)), Kit.STRUCTURE)
	var stairs := -1
	if rows > 1 and (kind == TENEMENT and _rng.randf() < 0.55 or kind == FLATS and not street and _rng.randf() < 0.6):
		stairs = _rng.randi_range(1, cols - 2)
		kit.fire_escape(wall.translated_local(Vector3(col_x.call(stairs), 0, 0)), minf(top, 30.0), cell.y)
	var door_x := INF
	if t.get("door_side", -1) == side:
		door_x = (t.door_bay + 0.5 - t.plan[side].size() * 0.5) * 2.9
	for k in cols:
		if absi(k - stairs) <= 1 and stairs >= 0:
			continue
		var column := _rng.randf()
		for f in rows:
			if f == 0 and absf(col_x.call(k) - door_x) < 1.8 + cell.x * 0.5:
				continue # nothing in front of the sign over the door
			var spot := wall.translated_local(Vector3(col_x.call(k), 4.4 + f * cell.y, 0))
			if kind == FLATS and column < 0.36:
				kit.balcony(spot.translated_local(Vector3(0, 0.1, 0)), cell.x - 0.25)
			elif kind == TENEMENT and _rng.randf() < 0.3:
				kit.ac_unit(spot.translated_local(Vector3(0, 0.32, 0)))
			elif kind == TENEMENT and _rng.randf() < 0.1:
				# a room somebody built on without asking
				kit.box(Vector3(cell.x, 2.0, 1.2), kit.pick([kit.rusty, kit.green, kit.tarp]), spot.translated_local(Vector3(0, 1.25, 0.6)))
				kit.box(Vector3(0.9, 0.7, 0.06), kit.glow(Color("ff9a4a"), 0.8), spot.translated_local(Vector3(0, 1.4, 1.2)), Kit.GLOW)
			elif kind == FLATS and _rng.randf() < 0.1:
				kit.ac_unit(spot.translated_local(Vector3(0, 0.3, 0)))
	if kind == INDUSTRY and not t.bare:
		for k in 3:
			var lx := -width * 0.36 + k * 0.5
			kit.bar(wall * Vector3(lx, 0.2, 0.35), wall * Vector3(lx, top, 0.35), 0.16, kit.pipe, Kit.STRUCTURE, 10)
		for yy in [6.0, 10.0]:
			kit.bar(wall * Vector3(-width * 0.5, yy, 0.6), wall * Vector3(width * 0.5, yy, 0.6), 0.24, kit.rusty, Kit.STRUCTURE, 10)
			for k in 3:
				kit.box(Vector3(0.12, 0.7, 0.8), kit.dark, wall.translated_local(Vector3((k - 1) * width * 0.35, yy, 0.4)))
	elif kind == GLASS and not t.bare:
		for f in range(8, rows, 8):
			kit.box(Vector3(width - 2.0, 0.5, 0.5), kit.dark, wall.translated_local(Vector3(0, 4.4 + f * 3.0, 0.1)), Kit.STRUCTURE)
		return
	if not t.bare:
		kit.drainpipe(wall.translated_local(Vector3(width * 0.5 - 0.35, 0, 0)), top)
	if not t.bare and _rng.randf() < 0.5:
		kit.drainpipe(wall.translated_local(Vector3(-width * 0.5 + 0.45, 0, 0)), top * 0.8)

	# street level: awnings, signs, posters, paint, bundles of cable
	_columns(t, low, side, width, door_x)
	var bays: int = t.plan[side].size()
	for k in bays:
		if t.get("door_side", -1) == side and t.door_bay == k:
			continue
		var bay := low.translated_local(Vector3((k + 0.5 - bays * 0.5) * 2.9, 0, 0))
		if tidy:
			break
		var what := _rng.randf()
		var kind_of_bay: int = t.plan[side][k]
		if street and kind_of_bay == 1 and what < 0.6:
			kit.awning(bay, 2.6)
		elif kind_of_bay != 0 and kind_of_bay != 3:
			continue
		elif what < 0.3:
			kit.posters(bay)
		elif what < 0.55:
			kit.graffiti(bay)
	for k in 0 if tidy else 3:
		kit.cable(low * Vector3(-width * 0.5, 3.85 - k * 0.09, 0.06), low * Vector3(width * 0.5, 3.8 - k * 0.12, 0.06), 0.08 + 0.05 * k, 0.03)
	if street and not t.bare:
		var live := _rng.randf() < 0.8
		var sx := (width * 0.5 - 0.9) * (1.0 if _rng.randf() < 0.5 else -1.0)
		if _rng.randf() < 0.75:
			kit.blade_sign(wall.translated_local(Vector3(sx, 0, 0)), _rng.randf_range(7.0, 8.5), c, live)
		if _rng.randf() < 0.45:
			kit.thai_sign(wall.translated_local(Vector3(-sx * 0.6, 0, 0.1)), 5.0, neon[_rng.randi_range(0, 3)])
		if _rng.randf() < 0.3:
			kit.camera_(low.translated_local(Vector3(-sx, 0, 0)), 3.5)

## Half-round columns between the bays, a rounded sill under every shop window and a moulding under the signs.
func _columns(t: Dictionary, low: Transform3D, side: int, width: float, door_x: float) -> void:
	var bays: int = t.plan[side].size()
	var skin: Dictionary = kit.steel if t.kind == GLASS or tidy else kit.concrete
	for k in bays + 1:
		var x := (k - bays * 0.5) * 2.9
		if absf(x) > width * 0.5 - 0.2:
			continue
		kit.put(_column(), skin, low.translated_local(Vector3(x, 0.2, 0.0)))
	for k in bays if low.basis.z.dot(Vector3(t.o.x, 0, t.o.y)) > 0.0 else 0: # the alley does without
		var x := (k + 0.5 - bays * 0.5) * 2.9
		if absf(x - door_x) < 0.1:
			continue
		kit.bar(low * Vector3(x - 1.33, 3.24, 0.02), low * Vector3(x + 1.33, 3.24, 0.02), 0.055, skin, Kit.DETAIL, 8)
		if t.plan[side][k] == 1:
			kit.box(Vector3(2.6, 0.13, 0.17), skin, low.translated_local(Vector3(x, 0.68, 0.055)))

func _column() -> Mesh:
	return M.turned([Vector2(0.17, 0), Vector2(0.17, 0.3), Vector2(0.115, 0.42), Vector2(0.11, 2.62), Vector2(0.13, 2.68), Vector2(0.115, 2.76), Vector2(0.115, 2.86), Vector2(0.16, 2.98), Vector2(0.16, 3.06), Vector2(0.02, 3.1)], 7, PI)

## The lanes between the four buildings of a block.
func _alley(cx: float, cz: float, towers: Array) -> void:
	var c: Color = [Color("ff7a2a"), Color("3fe0a0"), Color("ff3d6b")][_rng.randi_range(0, 2)]
	_light(Vector3(cx, 3.4, cz), c.lerp(Color("ffb080"), 0.35), 1.3, 11.0, 1.4)
	_light(Vector3(cx, 3.0, cz + 9.0 * (1 if _rng.randf() < 0.5 else -1)), Color("ff9a50"), 1.3, 8.0, 1.5)
	kit.bar(Vector3(cx - 1.6, 5.2, cz), Vector3(cx + 1.6, 5.2, cz), 0.02, kit.cable_mat)
	kit.put(M.cylinder(0.08, 0.3, 0.22, 12), kit.dark, Kit.at(cx, 5.0, cz))
	kit.put(M.sphere(0.1), kit.glow(c, 6), Kit.at(cx, 4.86, cz), Kit.GLOW)
	if tidy:
		_districts.planters(cx, cz)
	# rubbish lines one wall of each lane and leaves the other side free to walk
	for arm in 0 if tidy else 4:
		var f := Transform3D(Basis(Vector3.UP, arm * PI / 2), Vector3(cx, 0, cz))
		var t: Dictionary = towers[[3, 1, 0, 2][arm]] # the building on the +x side of this arm
		var edge: float = absf((t.x - cx) if arm % 2 == 0 else (t.z - cz)) - (t.w if arm % 2 == 0 else t.d) * 0.5 - 0.13
		var turn := arm * PI / 2 - PI / 2
		var what := _rng.randf()
		var p := f * Vector3(edge - 0.6, 0, 5.2)
		if what < 0.5:
			kit.dumpster(p.x, p.z, turn)
			p = f * Vector3(edge - 0.35, 0, 7.2)
			kit.bags(p.x, p.z, 7)
		elif what < 0.75:
			kit.boxes(p.x, p.z, 5)
			p = f * Vector3(edge - 0.35, 0, 6.8)
			kit.bags(p.x, p.z, 4)
		else:
			p = f * Vector3(edge - 0.5, 0, 6.0)
			kit.cabinet(p.x, p.z, turn, neon[_rng.randi_range(0, 3)])
			p = f * Vector3(edge - 0.3, 0, 8.0)
			kit.bags(p.x, p.z, 3)
		p = f * Vector3(0, 0, 7.5)
		kit.litter(p.x, p.z, 2.2, 12)
		for k in 4:
			var yy := _rng.randf_range(5.5, 13.0)
			kit.cable(f * Vector3(-1.7, yy, 3.0 + k * 2.6), f * Vector3(1.7, yy + _rng.randf_range(-1, 1), 3.4 + k * 2.6), 0.35)
		if _rng.randf() < 0.5:
			p = f * Vector3(0.2, 0.2, _rng.randf_range(2, 10))
			kit.steam(p, _rng.randf_range(3.0, 4.5))
	# bridges between neighbours, high enough to walk under
	for pair in [[0, 1], [2, 3], [0, 2], [1, 3]]:
		var a: Dictionary = towers[pair[0]]
		var b: Dictionary = towers[pair[1]]
		if _rng.randf() > 0.42:
			continue
		if minf(a.y, b.y) < 13.0:
			continue
		var along_x: bool = pair[1] - pair[0] == 1
		var y := _rng.randf_range(7.5, minf(a.y, b.y) - 4.0)
		var mid := Vector3((a.x + b.x) * 0.5, y, (a.z + b.z) * 0.5)
		var f := Transform3D(Basis(Vector3.UP, 0.0 if along_x else PI / 2), mid)
		kit.box(Vector3(6.4, 2.6, 2.2), kit.rusty, f, Kit.STRUCTURE)
		var span := Vector3(6.4, 3.0, 2.6) if along_x else Vector3(2.6, 3.0, 6.4)
		kit.overhead.append(AABB(mid - span * 0.5, span))
		for s in [-1.0, 1.0]:
			kit.box(Vector3(5.6, 0.9, 0.06), kit.glass, f.translated_local(Vector3(0, 0.25, s * 1.11)), Kit.STRUCTURE)
			kit.box(Vector3(5.6, 0.1, 0.05), kit.glow(c, 1.6), f.translated_local(Vector3(0, -0.75, s * 1.13)), Kit.GLOW)
			for k in 5:
				kit.box(Vector3(0.1, 2.7, 0.1), kit.dark, f.translated_local(Vector3((k - 2) * 1.4, 0, s * 1.14)))
		kit.box(Vector3(6.4, 0.2, 2.6), kit.dark, f.translated_local(Vector3(0, -1.35, 0)), Kit.STRUCTURE)

## A point outside the city wall; to the south, across the harbour.
func _beyond(a: float, r: float) -> Vector3:
	var p := Vector3(cos(a), 0, sin(a)) * r / maxf(absf(cos(a)), absf(sin(a)))
	if p.z > 170.0:
		p.z += 150.0
	return p

## Far ring of towers, with a few corporate giants above the smog.
func _build_skyline() -> void:
	for i in 110:
		var a := TAU * i / 110.0
		var pos := _beyond(a, _rng.randf_range(212, 285))
		var w := _rng.randf_range(12, 22)
		var d := _rng.randf_range(12, 22)
		var h := _rng.randf_range(24, 90)
		var kind := _rng.randi_range(0, 2)
		var c: Color = NEON[i % 4]
		var tiers := [[1.0, 0.7], [0.7, 0.3]] if h > 50 else [[1.0, 1.0]]
		var y := 0.0
		for t in tiers:
			var mi := _wall(Vector3(pos.x, y, pos.z), w * t[0], d * t[0], 0.6, h * t[1], _wall_mat, kind, WALLS[i % 6], c, 0.34)
			_far(mi)
			y += h * t[1]
			kit.box(Vector3(w * t[0] + 0.8, 1.2, d * t[0] + 0.8), kit.dark, Kit.at(pos.x, y, pos.z), Kit.GLOW)
		kit.box(Vector3(w * 0.3, 5, d * 0.3), kit.dark, Kit.at(pos.x, y + 2.5, pos.z), Kit.GLOW)
		kit.bar(pos + Vector3(0, y, 0), pos + Vector3(0, y + 14, 0), 0.25, kit.dark, Kit.GLOW)
		kit.put(M.sphere(0.6), kit.glow(Color("ff2030"), 6), Kit.at(pos.x, y + 14, pos.z), Kit.GLOW)
	var giants := [["HELIX", 0.62, Color("7fd4ff")], ["OBEY", 2.0, Color("ff2f4a")], ["LUMINA", 3.6, Color("ff8a3d")], ["DEBT", 4.75, Color("ff3d8b")], ["HELIX", 5.6, Color("7fd4ff")]]
	for g in giants:
		var pos := _beyond(g[1], 315.0)
		var y := 0.0
		for t in 5:
			var w := 52.0 - t * 9.0
			var h: float = [46.0, 40.0, 34.0, 28.0, 20.0][t]
			_far(_wall(Vector3(pos.x, y, pos.z), w, w, 1.0, h, _wall_mat, GLASS, Color("1c1f26"), g[2], 0.45))
			y += h
			kit.box(Vector3(w + 2.0, 1.6, w + 2.0), kit.dark, Kit.at(pos.x, y, pos.z), Kit.GLOW)
			kit.box(Vector3(w + 2.3, 0.5, w + 2.3), kit.glow(g[2], 1.4), Kit.at(pos.x, y - 0.4, pos.z), Kit.GLOW)
		# the name, on the side that faces the city
		var side := roundi(atan2(-pos.x, -pos.z) / (PI / 2))
		var b := Basis(Vector3.UP, side * PI / 2)
		kit.text(g[0], 13.0, kit.glow(g[2], 2.2), Transform3D(b, Vector3(pos.x, 64, pos.z) + b.z * 23.0), Kit.GLOW, 0.8)
		for k in 3:
			kit.put(M.sphere(0.9), kit.glow(Color("ff2030"), 7), Kit.at(pos.x + (k - 1) * 7.0, y + 2.0, pos.z), Kit.GLOW)
	# searchlights over the rooftops
	for p in [Vector3(-90, 40, -215), Vector3(215, 45, 40), Vector3(-215, 42, 110)]:
		var cone := M.add(self, M.cylinder(9.0, 0.5, 150.0), _beam_mat(Color(0.55, 0.65, 0.8, 0.035)), p, false)
		cone.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		_beams.append(cone)
		_beam_feet.append(p)
	for p in [Vector3(-215, 30, -90), Vector3(215, 26, -160), Vector3(120, 20, 330), Vector3(-150, 24, 320)]:
		kit.steam(p, 55.0)

func _far(mi: MeshInstance3D) -> void:
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _light(pos: Vector3, color: Color, energy: float, range_m: float, fog := 1.0) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = color
	o.light_energy = energy
	o.omni_range = range_m
	o.light_volumetric_fog_energy = fog
	o.distance_fade_enabled = true
	o.distance_fade_begin = 90.0
	o.distance_fade_length = 30.0
	add_child(o)
	return o

func _build_venue(key: String) -> void:
	var p: Dictionary = PLACES[key]
	var x: float = p.b.x * 40.0
	var z: float = p.b.y * 40.0
	var cz := z - 5.0
	var col := Color(p.c)
	var h: float = p.h
	var front := z + 3.0
	var kind: int = {"home": FLATS, "noodle": TENEMENT, "corp": GLASS, "club": INDUSTRY, "ripper": TENEMENT, "den": INDUSTRY, "courier": INDUSTRY, "gym": FLATS, "loft": GLASS}[key]
	var r := 1.6 if kind == GLASS else 0.5
	var wall: Color = Color("3a404b") if kind == GLASS else WALLS[PLACES.keys().find(key) % 6]
	_wall(Vector3(x, 0, cz), 20, 16, r, h, _wall_mat, kind, wall, col, 0.42)
	var plan := _plan_bays(20.3, 16.3)
	_wall(Vector3(x, 0, cz), 20.3, 16.3, r + 0.15, 4.3, _front_mat, kind, wall, col, 0.4).set_instance_shader_parameter("bay_plan", _pack(plan))
	kit.hide_behind(Vector3(x, h * 0.5, cz), Vector3(20, h, 16))
	kit.put(M.prism(M.outline(20.5, 16.5, r + 0.25, 4), 0.8, true, 0.15, true), kit.concrete if kind != GLASS else kit.dark, Transform3D(Basis(), Vector3(x, h, cz)), Kit.STRUCTURE)
	_ring_strip(20.6, 16.6, r + 0.3, 0.12, Vector3(x, h + 0.2, cz), kit.glow(col, 2.2))
	kit.put(M.prism(M.outline(20.8, 16.8, r + 0.4, 4), 0.3, true, 0.06, true), kit.concrete, Transform3D(Basis(), Vector3(x, 4.2, cz)), Kit.STRUCTURE)
	solids.append(AABB(Vector3(x - 10, 0, z - 13), Vector3(20, h, 16)))
	for o in [-5.0, 5.0]:
		kit.roof(x + o, cz, 9, 14, h + 0.75, kind)

	# entrance: steel surround, glass, mullions, canopy with a light under it
	var f := Kit.at(x, 0, front + 0.15)
	kit.box(Vector3(5.6, 4.0, 0.35), kit.dark, f.translated_local(Vector3(0, 2.1, 0.05)), Kit.STRUCTURE)
	kit.box(Vector3(3.9, 3.4, 0.1), kit.glass, f.translated_local(Vector3(0, 1.9, 0.22)), Kit.STRUCTURE)
	var inside := M.add(self, _door_mesh, _door_glow(col.lerp(Color("ffb070"), 0.35)), Vector3(x, 1.9, front + 0.43), false)
	inside.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for o in [-1.95, -0.65, 0.65, 1.95]:
		kit.box(Vector3(0.09, 3.4, 0.09), kit.steel, f.translated_local(Vector3(o, 1.9, 0.31)))
	for yy in [0.7, 2.9]:
		kit.box(Vector3(3.9, 0.08, 0.08), kit.steel, f.translated_local(Vector3(0, yy, 0.31)))
	for o in [-2.35, 2.35]:
		kit.box(Vector3(0.1, 3.6, 0.1), kit.glow(col, 2.6), f.translated_local(Vector3(o, 2.0, 0.28)), Kit.GLOW)
	kit.box(Vector3(4.8, 0.1, 0.1), kit.glow(col, 2.6), f.translated_local(Vector3(0, 3.85, 0.28)), Kit.GLOW)
	kit.put(M.rounded_box(7.4, 0.3, 2.3, 0.4, 0.08), kit.rusty if kind != GLASS else kit.steel, Kit.at(x, 4.35, front + 1.15), Kit.STRUCTURE)
	kit.box(Vector3(6.6, 0.05, 0.12), kit.glow(col, 2.0), f.translated_local(Vector3(0, 4.32, 1.95)), Kit.GLOW)
	for o in [-3.2, 3.2]:
		kit.bar(Vector3(x + o, 4.6, front + 2.0), Vector3(x + o, 6.4, front + 0.2), 0.03, kit.steel)
	# sign: steel panel on brackets, tube border, raised lettering
	kit.box(Vector3(13.4, 2.7, 0.3), kit.dark, f.translated_local(Vector3(0, 6.85, 0.3)), Kit.STRUCTURE)
	for k in 9:
		kit.box(Vector3(0.05, 2.6, 0.04), kit.steel, f.translated_local(Vector3((k - 4) * 1.6, 6.85, 0.46)))
	for yy in [5.55, 8.15]:
		kit.box(Vector3(13.4, 0.09, 0.09), kit.glow(col, 2.8), f.translated_local(Vector3(0, yy, 0.5)), Kit.GLOW)
	for xx in [-6.68, 6.68]:
		kit.box(Vector3(0.09, 2.7, 0.09), kit.glow(col, 2.8), f.translated_local(Vector3(xx, 6.85, 0.5)), Kit.GLOW)
	kit.text(p.n, 1.35, kit.glow(col, 2.3), f.translated_local(Vector3(0, 6.85, 0.56)), Kit.GLOW, 0.14)
	_light(Vector3(x, 3.6, front + 2.6), col, 3.0, 13.0, 1.5)

	# the other sides and the upper floors
	var t := {"x": x, "z": cz, "w": 20.0, "d": 16.0, "h": h, "kind": kind, "y": h, "o": Vector2(0, -1), "plan": plan, "bare": false}
	for side in [1, 2, 3]:
		_dress(t, side, col)
	if kind != GLASS:
		for k in 5:
			kit.ac_unit(f.translated_local(Vector3(_rng.randf_range(-8, 8), _rng.randf_range(9.0, maxf(9.4, h - 1.5)), -0.15)))
		for o in [-9.6, 9.6]:
			kit.drainpipe(f.translated_local(Vector3(o, 0, 0)), h)
	kit.camera_(f.translated_local(Vector3(4.0, 0, 0)), 4.0)
	match key:
		"noodle":
			kit.roof_sign(f, h, "อาหาร 24 ชม.", Color("ff5a3d"), 2.0)
		"club":
			kit.roof_sign(f, h, "AFTERGLOW", col, 2.6)
		"home":
			kit.screen(f.translated_local(Vector3(5.6, 14.5, -0.15)), 6.8, 4.0, 1, "RENT DUE")
		"corp":
			for o in [-9.0, 9.0]:
				kit.box(Vector3(0.5, h - 10.0, 0.5), kit.glow(col, 1.2), f.translated_local(Vector3(o, h * 0.5 + 4.0, 0.1)), Kit.GLOW)
			kit.screen(f.translated_local(Vector3(0, 20.0, -0.15)), 9.0, 14.5, 0, "WE SEE\nPOTENTIAL")
			kit.roof_sign(f, h, "HELIX", col, 4.0)
		"loft":
			kit.roof_sign(f, h, "SKYLINE", col, 3.0)
		"gym":
			kit.graffiti(f.translated_local(Vector3(-6.0, 0, 0)))

	# pavement around it
	if key == "corp" or key == "loft":
		for o in [-13.0, 13.0]:
			kit.barrier(x + o, z + 12.0, 0.0)
			kit.barrier(x + o, z - 2.0, PI / 2)
	else:
		kit.pods(x - 13.0, z - 6.0, PI / 2, _rng.randi_range(1, 3))
		solids.append(AABB(Vector3(x - 14.3, 0, z - 9.1), Vector3(2.6, 5, 6.2)))
		if key in ["noodle", "home", "club", "den"]:
			kit.stall(x - 12.6, z + 7.0, 0.0, col)
		kit.dumpster(x + 11.0, z - 6.0, PI / 2)
		kit.bags(x + 11.0, z - 3.8, 8)
		kit.boxes(x + 11.0, z - 8.6, 5)
		kit.barrels(x + 11.0, z - 11.6, 4)
	kit.cabinet(x - 8.2, z + 3.75, 0.0, col)
	kit.litter(x, z + 9.0, 11.0, 26)
	kit.litter(x + 12.5, z - 6.0, 2.5, 14)
	kit.steam(Vector3(x + 12.6, 0.2, z - 1.5), 3.6)
	var d := door(key)
	var ring := M.add(self, M.torus(2.05, 2.25), M.neon(col, 2.2), Vector3(d.x, 0.3, d.z), false)
	ring.scale.y = 0.4
	rings[key] = ring

func _door_glow(c: Color) -> StandardMaterial3D:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.12, 0.45, 1.0])
	g.gradient.colors = PackedColorArray([c, c.darkened(0.55), c.darkened(0.88), c.darkened(0.96)])
	g.fill_to = Vector2(0, 1)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("07090d")
	m.roughness = 0.12
	m.metallic = 0.4
	m.emission_enabled = true
	m.emission_texture = g
	m.emission_energy_multiplier = 1.3
	return m

func _build_plaza() -> void:
	var stone := kit.concrete
	# two propaganda pylons watch the square
	for e in [[-13.6, 5.0, PI / 2, 0, "SMILE"], [13.6, -5.0, -PI / 2, 3, "OBEY"]]:
		var py := Kit.at(e[0], 0, e[1], e[2])
		kit.box(Vector3(1.2, 2.4, 0.8), kit.dark, py.translated_local(Vector3(0, 1.2, 0)), Kit.STRUCTURE)
		kit.screen(py.translated_local(Vector3(0, 5.2, -0.3)), 3.1, 5.0, e[3], e[4])
		kit.box(Vector3(3.6, 5.6, 0.2), kit.rusty, py.translated_local(Vector3(0, 5.2, -0.1)), Kit.STRUCTURE)
		kit.block(e[0], e[1], 1.0, 1.4, 2.4)
	for e in [Vector2(-6, 14), Vector2(6, -14), Vector2(13.8, 8)]:
		kit.barrier(e.x, e.y, PI / 2 if absf(e.x) > 10 else 0.0)
	kit.litter(0, 0, 14.0, 60)
	kit.put(M.cylinder(4.9, 5.4, 0.9, 64), stone, Transform3D(Basis(), Vector3(0, 0.45, 0)), Kit.STRUCTURE)
	M.add(self, M.torus(4.6, 5.0), M.pbr(Color("8890b8"), 0.2, 0.9), Vector3(0, 0.92, 0))
	M.add(self, M.cylinder(4.6, 4.6, 0.04, 64), M.pbr(Color("0d4050"), 0.02, 0.7, 0.25), Vector3(0, 0.93, 0))
	solids.append(AABB(Vector3(-4, 0, -4), Vector3(8, 4, 8)))
	var hm := ShaderMaterial.new()
	hm.shader = HOLO
	holo = M.add(self, M.sphere(2.6), hm, Vector3(0, 6.6, 0), false)
	for i in 2:
		var tm := ShaderMaterial.new()
		tm.shader = HOLO
		tm.set_shader_parameter("color", NEON[i])
		tm.set_shader_parameter("strength", 1.8)
		halos.append(M.add(self, M.torus(3.7 + i * 0.8, 3.85 + i * 0.8), tm, Vector3(0, 6.6, 0), false))
	M.add(self, M.cylinder(0.4, 2.4, 4.0), _beam_mat(Color(0.2, 0.9, 0.85, 0.07)), Vector3(0, 2.9, 0), false)
	_light(Vector3(0, 6.6, 0), NEON[0], 4.0, 20.0, 2.0)
	var spots := [Vector2(-11, -11), Vector2(11, -11), Vector2(-11, 11), Vector2(11, 11)]
	for i in 4:
		_tree(spots[i].x, spots[i].y, Color("ff5fa8") if i % 2 else Color("2fd8c8"))
	for s in [-1.0, 1.0]:
		var bx: float = s * 9.0
		kit.put(M.rounded_box(1.1, 0.18, 3.6, 0.1, 0.05), kit.rusty, Transform3D(Basis(), Vector3(bx, 0.85, 0)), Kit.STRUCTURE)
		kit.put(M.rounded_box(0.18, 0.8, 3.6, 0.07, 0.05), kit.rusty, Transform3D(Basis(), Vector3(bx + s * 0.55, 1.15, 0)), Kit.STRUCTURE)
		for o in [-1.5, 1.5]:
			kit.put(M.rounded_box(0.9, 0.65, 0.2, 0.06), kit.steel, Transform3D(Basis(), Vector3(bx, 0.2, o)), Kit.STRUCTURE)
		solids.append(AABB(Vector3(bx - 0.7, 0, -2), Vector3(1.4, 2, 4)))

func _beam_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _tree(x: float, z: float, c: Color) -> void:
	var bark := M.pbr(Color("4a3a55"), 0.8)
	M.add(self, M.cylinder(0.18, 0.34, 3.2, 12), bark, Vector3(x, 1.8, z))
	M.add(self, M.cylinder(1.1, 0.9, 0.6), M.pbr(Color("2c2950"), 0.3, 0.6), Vector3(x, 0.5, z))
	# thousands of small glowing leaves in one instanced draw
	var leaf := M.leaf(0.17, 0.32)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = c.darkened(0.45)
	lm.emission_enabled = true
	lm.emission = c
	lm.emission_energy_multiplier = 0.28
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.surface_set_material(0, lm)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = leaf
	mm.instance_count = 1400
	for i in mm.instance_count:
		var v := Vector3(_rng.randfn(), _rng.randfn() * 0.7, _rng.randfn()).normalized() * pow(_rng.randf(), 0.3)
		var basis := Basis.from_euler(Vector3(_rng.randf() * TAU, _rng.randf() * TAU, 0))
		mm.set_instance_transform(i, Transform3D(basis, v * Vector3(1.9, 1.5, 1.9) + Vector3(0, 4.2, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.position = Vector3(x, 0, z)
	add_child(mmi)
	_light(Vector3(x, 3.0, z), c, 1.6, 9.0)
	solids.append(AABB(Vector3(x - 0.6, 0, z - 0.6), Vector3(1.2, 3, 1.2)))

## A street lamp on the corner south-east of a crossing. Some no longer work.
func _lamp(x: float, z: float, c: Color, shadow: bool, on := true) -> void:
	var lx: float = x + 5.9 # on the pavement, just inside the curve of the kerb
	var lz: float = z + 5.9
	kit.put(M.turned([Vector2(0.27, 0.2), Vector2(0.27, 0.3), Vector2(0.21, 0.38), Vector2(0.17, 0.5), Vector2(0.17, 1.0), Vector2(0.2, 1.06), Vector2(0.19, 1.12), Vector2(0.12, 1.2)], 16), kit.steel, Kit.at(lx, 0, lz), Kit.STRUCTURE)
	kit.put(M.cylinder(0.075, 0.115, 5.2, 14), kit.rusty, Kit.at(lx, 3.7, lz), Kit.STRUCTURE)
	var prev := Vector3(lx, 6.25, lz) # a swan neck
	for k in range(1, 9):
		var a := PI * 0.56 * k / 8.0
		var p := Vector3(lx - 0.8 * (1.0 - cos(a)) - 0.04 * k, 6.25 + 0.72 * sin(a), lz)
		kit.bar(prev, p, 0.066, kit.rusty, Kit.STRUCTURE, 10)
		prev = p
	kit.put(M.sphere(1.0), kit.steel, Kit.at(lx - 1.5, 6.86, lz) * Transform3D(Basis.from_scale(Vector3(0.6, 0.14, 0.25)), Vector3.ZERO))
	kit.put(M.sphere(1.0), kit.glow(c, 5 if on else 0.05), Kit.at(lx - 1.55, 6.8, lz) * Transform3D(Basis.from_scale(Vector3(0.42, 0.11, 0.18)), Vector3.ZERO), Kit.GLOW)
	kit.put(M.rounded_box(0.46, 0.75, 0.3, 0.09, 0.05), kit.green, Kit.at(lx, 2.25, lz + 0.22))
	for yy in [2.38, 2.86]:
		kit.put(M.cylinder(0.135, 0.135, 0.05, 14), kit.dark, Kit.at(lx, yy, lz))
	kit.camera_(Kit.at(lx, 0, lz, PI * 0.75), 4.8)
	solids.append(AABB(Vector3(lx - 0.2, 0, lz - 0.2), Vector3(0.4, 6, 0.4)))
	if not on:
		return
	var s := SpotLight3D.new()
	s.position = Vector3(lx - 1.5, 6.6, lz)
	s.rotation.x = -PI / 2
	s.light_color = c.lerp(Color.WHITE, 0.15)
	s.light_energy = 9.0
	s.spot_range = 13.0
	s.spot_angle = 58.0
	s.light_volumetric_fog_energy = 1.7
	s.shadow_enabled = shadow
	s.distance_fade_enabled = true
	s.distance_fade_begin = 80.0
	add_child(s)

func _build_street_props() -> void:
	var n := 0
	for x in [-60.0, -20.0, 20.0, 60.0]:
		for z in [-60.0, -20.0, 20.0, 60.0]:
			# old sodium lamps, with the odd one swapped for a cold replacement
			var c: Color = [Color("ff9238"), Color("ff9238"), Color("5fe8d0"), Color("ff4a88")][(n * 7 + n / 4) % 4]
			n += 1
			_lamp(x, z, c, absf(x) < 30.0 and absf(z) < 30.0)
			# steam from a manhole, and rubbish blown against the kerbs
			if n % 2 == 0:
				kit.steam(Vector3(x + 1.5, 0.02, z + 10.0), 4.6)
			for o in [Vector2(4.1, 14), Vector2(-4.1, -12), Vector2(12, 4.1), Vector2(-13, -4.1)]:
				kit.litter(x + o.x, z + o.y, 0.5 if absf(o.x) < 5.0 else 3.0, 5, 0.012)
	# bollards along the kerbs: some bent, some gone, few still lit
	for bi in range(-2, 3):
		for bj in range(-2, 3):
			for k in range(-3, 4):
				if _rng.randf() < 0.2:
					continue
				var b := Kit.at(bi * 40 + k * 3.4, 0.2, bj * 40 + 15.0)
				if _rng.randf() < 0.2:
					b = b * Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4))), Vector3.ZERO)
				kit.put(M.turned([Vector2(0.17, 0), Vector2(0.17, 0.05), Vector2(0.125, 0.1), Vector2(0.105, 0.2), Vector2(0.1, 0.72), Vector2(0.125, 0.76), Vector2(0.125, 0.8), Vector2(0.105, 0.87), Vector2(0.06, 0.92), Vector2(0.0, 0.94)]), kit.steel, b)
				kit.put(M.cylinder(0.112, 0.112, 0.1, 14), kit.yellow, b.translated_local(Vector3(0, 0.58, 0)))
				if _rng.randf() < 0.4:
					kit.put(M.cylinder(0.129, 0.129, 0.035, 14), kit.glow(Color("ff8a2a"), 3), b.translated_local(Vector3(0, 0.78, 0)), Kit.GLOW)

## Cables, lanterns and advertising over the streets.
func _build_overhead() -> void:
	for i in range(-2, 3):
		for j in range(-2, 3):
			var cx := i * 40.0
			var cz := j * 40.0
			for k in 3: # across the road to the east, then to the south
				var o := _rng.randf_range(-13, 13)
				var y := _rng.randf_range(8.5, 12.5)
				if i < 2:
					_span(Vector3(cx + 13.2, y, cz + o), Vector3(cx + 26.8, y + _rng.randf_range(-1.5, 1.5), cz + o + _rng.randf_range(-3, 3)))
				if j < 2:
					o = _rng.randf_range(-13, 13)
					_span(Vector3(cx + o, y, cz + 13.2), Vector3(cx + o + _rng.randf_range(-3, 3), y + _rng.randf_range(-1.5, 1.5), cz + 26.8))
	for a in ADS:
		var x: float = a[0].x * 40.0 + a[1].x * 7.5
		var z: float = a[0].y * 40.0 + a[1].y * 7.5
		var wall := _side(x, z, 12.0, 12.0, a[2]).translated_local(Vector3(0, 0, 0.5))
		var tall: bool = a[3] == 0 or a[3] == 3
		var size := Vector2(5.4, 8.7) if tall else Vector2(8.6, 5.0)
		var y := 13.0 if tall else 11.0
		kit.screen(wall.translated_local(Vector3(0, y, 0)), size.x, size.y, a[3], a[4])
		_light(wall * Vector3(0, y - 2.0, 4.0), [Color("ff3a50"), Color("ff7a3a"), Color("ff4a90"), Color("40d0e0")][a[3]], 2.5, 15.0, 1.5)

## A few cables together, now and then with lanterns on them.
func _span(a: Vector3, b: Vector3) -> void:
	var sag := _rng.randf_range(0.6, 1.4)
	var over := Districts.shut((a.x + b.x) * 0.5, (a.z + b.z) * 0.5) # there are houses there now
	for k in _rng.randi_range(1, 3):
		if over:
			continue
		kit.cable(a + Vector3(0, k * 0.2, 0), b + Vector3(0, k * 0.28, 0), sag + k * 0.15, 0.025, true)
	if _rng.randf() < lantern_share:
		var lamp := kit.loose(kit.glow(Color("ff4a30") if _rng.randf() < 0.6 else Color("ffa040"), 1.7))
		if over:
			return
		for k in range(1, 6):
			var t := k / 6.0
			var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t) + 0.35, 0)
			kit.put(M.sphere(0.24), lamp, Kit.at(p.x, p.y, p.z), Kit.GLOW)
			kit.put(M.cylinder(0.1, 0.1, 0.52, 8), kit.loose(kit.dark), Kit.at(p.x, p.y, p.z), Kit.LITTER)

func animate(t: float) -> void:
	holo.rotation.y = t * 0.3
	halos[0].rotation = Vector3(t * 0.7, 0, 0.3)
	halos[1].rotation = Vector3(1.2, t * 0.5, 0)
	for k in _beams.size():
		var tilt := Basis.from_euler(Vector3(0.5 + 0.2 * sin(t * 0.13 + k), t * 0.11 + k * 2.1, 0))
		_beams[k].basis = tilt
		_beams[k].position = _beam_feet[k] + tilt.y * 75.0
	var i := 0
	for key in rings:
		var s := (1.16 if key == near_ring else 1.0) + sin(t * (7.0 if key == near_ring else 3.0) + i) * 0.06
		rings[key].scale = Vector3(s, 0.4, s)
		i += 1
