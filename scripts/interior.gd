extends Node3D
## One room at a time, built when the player walks in and dropped when they leave.
## Local coordinates: x across, z deep, the way out at the +z end. Everything is sized for people
## who are nearly three metres tall, like the rest of the city.

const M = preload("res://scripts/mesh_lib.gd")
const Kit = preload("res://scripts/city_kit.gd")
const Person = preload("res://scripts/character.gd")
const State = preload("res://scripts/state.gd")
const Revue = preload("res://scripts/revue.gd")
const Dance = preload("res://scripts/dance.gd")
const Business = preload("res://scripts/business.gd")
const WireMap = preload("res://scripts/wire_map.gd")
const Order = preload("res://scripts/order.gd")
const Districts = preload("res://scripts/districts.gd")
const ROOM = preload("res://shaders/room.gdshader")
const WINDOW = preload("res://shaders/window.gdshader")
const TILE = preload("res://shaders/tile.gdshader")
## Rooms stand here, far outside the city, so neither can be seen from the other.
const SPOT := Vector3(1000, 0, 0)

## kind: [width, depth, height, wall kind, floor kind, wall low, wall high, floor a, floor b, grime, lamp, ambient]
const PLANS := {
	"home": [9.5, 9.0, 4.6, 2, 3, "4a4f58", "6a6660", "4a4c52", "3a3c42", 0.6, "ffb070", 0.55],
	"noodle": [15.0, 13.0, 5.0, 4, 0, "5a2a20", "7a5a40", "5a4a40", "2c2422", 0.6, "ff9a50", 0.5],
	"corp": [21.0, 17.0, 6.4, 2, 0, "7a828c", "a6adb6", "5a6068", "4c525a", 0.05, "cfe4ff", 0.8],
	"club": [21.0, 17.0, 6.4, 3, 2, "2a2430", "2c2634", "1c1a22", "141218", 0.4, "ff3d8b", 0.3],
	"ripper": [14.0, 12.0, 5.0, 1, 0, "6f8f8a", "a8aea6", "7a807c", "5e6462", 0.75, "c8fff0", 0.6],
	"den": [14.0, 13.0, 4.8, 3, 3, "262c2a", "2e3432", "3a3e40", "2a2e30", 0.5, "5dff8a", 0.35],
	"courier": [17.0, 13.0, 5.6, 2, 2, "6a4a30", "5c5a58", "4a4846", "3a3836", 0.6, "ffc890", 0.6],
	"gym": [19.0, 15.0, 5.8, 3, 2, "5a2626", "55524e", "343236", "28262a", 0.6, "ffd8b0", 0.6],
	"loft": [36.0, 30.0, 8.0, 4, 1, "4a3a30", "6e675e", "5a4232", "47331f", 0.0, "ffcf98", 0.6],
	"store": [14.0, 12.0, 4.8, 1, 0, "8a8f8a", "b0b0a4", "8c8c84", "74746c", 0.5, "e8fff0", 0.75],
	"pawn": [12.0, 11.0, 4.8, 4, 1, "4a3626", "5e5040", "4a3a2c", "382a20", 0.7, "ffb060", 0.45],
	"pharmacy": [12.0, 11.0, 4.8, 1, 0, "a4b4b0", "c0c6c0", "98a09c", "848c88", 0.35, "e0fff8", 0.8],
	"bar": [15.0, 12.0, 4.8, 4, 1, "3a2420", "4a3030", "3c2a20", "2c1e18", 0.6, "ff7a40", 0.4],
	"capsules": [11.0, 14.0, 5.2, 2, 4, "8a8478", "a8a294", "3a4454", "323a48", 0.45, "ffd0a0", 0.6],
	"arcade": [15.0, 13.0, 4.8, 3, 4, "241c3a", "2a2044", "2e1c4a", "1c2448", 0.4, "a060ff", 0.35],
	"laundry": [13.0, 11.0, 4.6, 1, 0, "5a8a94", "a4aaa2", "8a8e88", "5c7c84", 0.65, "f0fff4", 0.7],
	"flat": [12.0, 12.0, 4.6, 0, 1, "5a6a58", "8a806c", "5c4634", "4a3828", 0.85, "ffb878", 0.5],
	"lobby": [18.0, 14.0, 6.4, 2, 0, "6c737c", "989ea6", "3c4148", "30343a", 0.05, "d8e8ff", 0.75],
	"servers": [15.0, 14.0, 5.0, 2, 3, "3a4048", "4a5058", "3e4248", "34383e", 0.1, "70b8ff", 0.4],
	"workshop": [16.0, 13.0, 5.8, 3, 2, "54504c", "605c56", "3c3a38", "2c2a28", 0.8, "ffc080", 0.55],
	"warehouse": [18.0, 16.0, 7.0, 2, 2, "4e5450", "5c625e", "44423e", "34322e", 0.7, "ffd8a0", 0.5],
	"farm": [16.0, 14.0, 5.4, 2, 3, "8a8e90", "a0a4a6", "4c5254", "3e4446", 0.3, "ff50c8", 0.45],
	"lounge": [17.0, 14.0, 5.6, 4, 1, "4a1626", "5e2230", "3a1a20", "281218", 0.15, "ff5a78", 0.42],
	"hotel": [14.0, 12.0, 5.0, 4, 4, "5a2438", "7a3a4c", "4a1c34", "3a1628", 0.1, "ff9ab0", 0.55],
	"karaoke": [14.0, 12.0, 4.8, 3, 4, "2e1a48", "3a2258", "3a1a4c", "2a1840", 0.2, "d070ff", 0.45],
	"revue": [21.0, 18.0, 6.8, 4, 1, "3a1430", "4a1c3a", "2e141c", "1c0c12", 0.1, "ff6a9a", 0.34],
	"bones": [16.0, 14.0, 4.6, 3, 2, "3a2c28", "4a3a34", "38322e", "2a2624", 0.85, "ff9a58", 0.34],
	"order": [18.0, 17.0, 6.8, 4, 1, "4a1c16", "6a3a22", "4a3020", "382218", 0.35, "ffa050", 0.42],
	"cloister": [24.0, 20.0, 4.8, 4, 1, "4a2418", "5e3424", "4a3020", "382218", 0.3, "ffa860", 0.5],
	"shack": [9.5, 9.0, 4.0, 3, 1, "5a4c3a", "6a5642", "4a3c2e", "382c22", 0.95, "ffa858", 0.5],
	"shrine": [13.0, 14.0, 5.6, 4, 1, "4a1c1a", "5e2a22", "3e281c", "2e1c14", 0.4, "ff9048", 0.4],
	"radio": [15.0, 13.0, 5.2, 4, 4, "2a2640", "3a3454", "2e2a48", "242038", 0.1, "b0a0ff", 0.5],
	"casino": [18.0, 14.0, 5.6, 4, 4, "4a1018", "5e1a20", "5a1420", "3e0e18", 0.1, "ffc880", 0.48],
	"water": [16.0, 13.0, 6.0, 1, 0, "5a8898", "8aa6ac", "7a8c90", "5e7278", 0.3, "a8e0ff", 0.6],
	"tea": [14.0, 12.0, 4.8, 4, 1, "4a3424", "6a5238", "6a4c30", "523a24", 0.1, "ffd8a0", 0.5],
	"dream": [16.0, 14.0, 5.2, 0, 4, "2a2444", "3a3260", "2a2648", "201c3a", 0.0, "b8a0ff", 0.5],
	"hive": [15.0, 13.0, 5.4, 4, 1, "6a4c24", "8a6a38", "6e5230", "563e24", 0.15, "ffd080", 0.6],
	"forge": [18.0, 15.0, 7.0, 3, 3, "3e342e", "4e443c", "3a3634", "2a2726", 0.9, "ff9a50", 0.45],
	"lobster": [17.0, 14.0, 5.4, 1, 2, "2a5a70", "4a7a88", "46545a", "38464c", 0.35, "90d8ff", 0.5],
}

var solids: Array[AABB] = []
var stations: Array = [] # {pos, label, menu}
var spawn := Vector3.ZERO
var way_out := Vector3.ZERO
var kind := ""
var size := Vector3.ZERO
var env: Environment
var kit: Kit
var accent: Color
var _rng := RandomNumberGenerator.new()
var _people: Array = []
var _spin: Array = []
var _lights: Array[OmniLight3D] = []
var _t := 0.0
## What lies under the quilt of a bed that can be slept in.
const SHEET := "9a9488"
const Quilt := preload("res://scripts/quilt.gd")
const Pool := preload("res://scripts/pool.gd")
const Tables := preload("res://scripts/tables.gd")
## A bed that is not in the room itself, for places that rent them out. Described like the stage of a bed (see _sleeper).
var cabin := {}
## The gambling tables: name -> {type, at, crew, node}. What lies on them is made anew for every game.
var tables := {}
## The one-armed bandits, and the one that somebody else plays: {slot, node, wait}.
var slots: Array = []
var _regular := {}
var _strip: Texture2D
## Where the player and a friend sit on an evening out (see _booth), or empty.
var booth := {}
var _shadows := 0
var _wet: Array = [] # the tiles of the shower in the loft
## Where things stand in the loft, for the scenes in homelife.gd.
var places := {}
## Koi: {node, middle, wide, pace, late}. They come to `fed` while it is a place in the world.
var _koi: Array = []
var fed = null
var _hungry := 0.0
var music := false # a record is on
var _platter: Node3D
var _clear: StandardMaterial3D # glass one can see through
## The show on the stage, in the room that has one.
var show: Revue
var beat := 0.0 # of the music, set from outside
## Free chairs, in pairs at one table, for the player and company. Described like the stage of a bed: `at` is the
## chair on the floor with +z the way it faces, `top` the height of the seat, `cam` where the camera stands and looks.
var seats: Array = []
var _guests: Array = []
## The city outside, in a room that has real windows, or null.
var view: Node3D
## How many people follow the player, for the hall of The Last Order. Set before build.
var flock := 0
## The rules, for the rooms of The Last Order that show who is home. Set before build.
var st: State
## The parts of the little Machine: which -> its meshes.
var _sister := {}
var _look_t := 0.0
## Whether the people on the benches clap.
var cheer := false
var _city # above, for the tables with a terminal
## Whether the terminal in this room works. Set before build.
var awake := false

func build(what: String, accent_: Color, seed_: int, font: Font, city, night: bool, owned: bool) -> void:
	kind = what
	accent = accent_
	_rng.seed = seed_
	position = SPOT
	var p: Array = PLANS[kind]
	size = Vector3(p[0], p[2], p[1])
	kit = Kit.new(self, font, city._grime, _rng)
	kit.keep_dry(p[9])
	way_out = Vector3(0, 0, size.z * 0.5 - 1.0)
	_shell(p, city._grime, city._normal)
	_door()
	match kind:
		"club":
			_city = city
			_club(night)
		"loft":
			_loft(owned)
		_:
			_city = city
			call("_" + kind)
	if Business.LIST.has(kind) and not owned:
		_for_sale()
	# as far in as there is room for, so that the camera fits behind the player
	for back in [4.6, 3.6, 3.0, 2.6]:
		spawn = Vector3(0, 0, size.z * 0.5 - back)
		if back < size.z * 0.4 and not blocked(SPOT + spawn, 0.6):
			break
	kit.flush()
	_reflect()

## The room's own air: no sky, no fog, light from lamps only.
func make_env(from: Environment) -> void:
	var p: Array = PLANS[kind]
	env = from.duplicate()
	if view == null: # otherwise the sky shows through the glass
		env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(p[10]).lerp(Color.WHITE, 0.45)
	env.ambient_light_energy = p[11]
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = false
	env.sdfgi_enabled = false
	env.volumetric_fog_enabled = false
	env.adjustment_saturation = 1.05

## `but` leaves out the space that one of the people in the room takes up.
func blocked(at: Vector3, r: float, but = null) -> bool:
	var p := at - SPOT
	if absf(p.x) > size.x * 0.5 - r or absf(p.z) > size.z * 0.5 - r:
		return true
	for b in solids + kit.blockers:
		if but != null and b == but:
			continue
		if p.x > b.position.x - r and p.x < b.end.x + r and p.z > b.position.z - r and p.z < b.end.z + r:
			return true
	return false

## How far the camera can back away from `from` along `dir` before it meets a wall or something tall.
func clear_distance(from: Vector3, dir: Vector3, want: float) -> float:
	var a := from - SPOT
	var lo := Vector3(-size.x * 0.5 + 0.35, 0.3, -size.z * 0.5 + 0.35)
	var hi := Vector3(size.x * 0.5 - 0.35, size.y - 0.35, size.z * 0.5 - 0.35)
	for i in 3:
		if absf(dir[i]) > 0.0001:
			want = minf(want, maxf(0.0, ((hi[i] if dir[i] > 0 else lo[i]) - a[i]) / dir[i]))
	for b in solids:
		var hit = b.intersects_segment(a, a + dir * want)
		if hit != null:
			want = minf(want, maxf(0.6, a.distance_to(hit) - 0.3))
	return want

## The one who serves the player at a spot, or null.
func server(at: Vector3) -> Node3D:
	var best: Node3D = null
	var closest := 5.4
	for p in _people:
		var d: float = p.node.global_position.distance_to(at)
		if d < closest and not p.dance:
			closest = d
			best = p.node
	return best

func space_of(who: Node3D):
	for p in _people:
		if p.node == who:
			return p.get("space")
	return null

## People on a dance floor change to another move every 8 beats, each with their own order. Now and then somebody spins.
func _dance(p: Dictionary, n: Node3D) -> void:
	var own: float = beat + p.turn * 8.0
	var q := fposmod(own, 8.0)
	if q < 2.0 and posmod(floori(own / 8.0), 4) == 0 and not p.get("booth", false):
		n.rotation.y = p.yaw + TAU * smoothstep(0.0, 2.0, q)
		n.dance(own, ["Spin steps"])
		return
	n.rotation.y = p.yaw
	n.dance(own, ["Groove", "Hands up"] if p.get("booth", false) else Dance.FLOOR, p.ahead)

func update(dt: float, player: Node3D, busy: Node3D = null) -> void:
	_t += dt
	for p in _people:
		var n: Node3D = p.node
		if p.has("path"): # a member on the way out or home
			if n.arrived():
				if not p.path.is_empty():
					n.go(SPOT + p.path.pop_front())
				elif p.leaves:
					_people.erase(p)
					n.queue_free()
					break
				else:
					p.erase("path")
			n.animate(dt, n.walk_on(dt))
			continue
		if p.has("going"):
			p.going -= dt
			if p.going < 0.0 and n.arrived():
				if n.position.distance_to(way_out) < 0.3:
					_people.erase(p)
					n.queue_free()
					break
				n.watch(null)
				n.go(SPOT + way_out)
			n.animate(dt, n.walk_on(dt))
			continue
		if p.has("dealing"):
			n.animate(dt, n.walk_on(dt))
			continue
		if n == busy or p.has("guest"): # acting something out with the player
			n.animate(dt, n.walk_on(dt))
			continue
		if p.dance:
			_dance(p, n)
			n.animate(dt, 0.0)
			continue
		var home: Vector3 = SPOT + p.home
		if n.arrived() and n.global_position.distance_to(home) > 0.1:
			n.go(home)
		var speed: float = n.walk_on(dt)
		var near: bool = player != null and player.position.y < 0.3 and n.global_position.distance_to(player.global_position) < (5.5 if p.met else 4.5)
		if speed == 0.0:
			var want: float = p.yaw
			if near:
				var to := player.global_position - n.global_position
				want = atan2(to.x, to.z)
			n.rotation.y = lerp_angle(n.rotation.y, want, 1.0 - exp(-dt * 5.0))
		if near != p.met:
			# look up from work, once, with a wave
			p.met = near
			n.watch(player if near else null)
			p.wave = 1.6 if near else 0.0
			n.act("Wave" if near else p.doing)
		elif p.wave > 0.0:
			p.wave -= dt
			if p.wave <= 0.0:
				n.act("")
		n.animate(dt, speed)
	if show:
		show.update(dt)
	for g in _guests: # they clap along to the last part of the show, or to a sermon
		var on: bool = g.claps and (cheer or (show != null and show.part == Revue.PARTS - 1))
		var gap := 0.05 + 0.13 * absf(sin((show.beat * PI if show else _t * 6.5) + g.late))
		for side in ["Left", "Right"]:
			var chest: Vector3 = Vector3(gap if side == "Left" else -gap, g.node.height() * 0.7, 0.55) + Vector3(0, -0.237, -0.305) * g.node.height() # they sit
			g.node.reach(chest if on else null, side)
		if kind == "order":
			g.node.watch(player)
		g.node.animate(dt, 0.0)
	_hungry = move_toward(_hungry, 1.0 if fed != null else 0.0, dt * 0.7)
	for k in _koi.size():
		var f: Dictionary = _koi[k]
		var a: float = _t * f.pace + f.late
		var at: Vector3 = f.middle + Vector3(cos(a) * f.wide.x, 0, sin(a) * f.wide.y)
		if fed != null:
			f.food = fed - SPOT + Vector3(cos(k * 1.05 + _t * 0.4), 0.0, sin(k * 1.05 + _t * 0.4) * 0.7) * (0.5 + 0.16 * (k % 3)) + Vector3(0, f.middle.y - fed.y, 0)
		at = at.lerp(f.food, smoothstep(0.0, 1.0, _hungry))
		var way: Vector3 = at - f.node.position
		if way.length() > 0.0005:
			f.node.rotation.y = lerp_angle(f.node.rotation.y, atan2(way.x, way.z), 1.0 - exp(-dt * 6.0))
		f.node.position = at
		f.node.get_child(1).rotation.y = 0.5 * sin(_t * 7.0 + f.late)
	if _regular:
		_play_on(dt)
	if kind == "cloister":
		_look_t -= dt
		if _look_t < 0.0:
			_look_t = 0.5
			_let_in()
	if _platter and music:
		_platter.rotate_y(dt * 3.5)
	for s in _spin:
		s.node.rotate_object_local(Vector3.UP, dt * s.speed)
	if kind == "club":
		for i in _lights.size():
			_lights[i].light_color = Color.from_hsv(fmod(_t * 0.07 + i * 0.23, 1.0), 0.8, 1.0)

# ---------- pieces ----------
func _at(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return Kit.at(x, y, z, yaw)

## A box standing on height y.
func _b(x: float, y: float, z: float, w: float, h: float, d: float, look: Dictionary) -> void:
	kit.box(Vector3(w, h, d), look, _at(x, y + h * 0.5, z), Kit.STRUCTURE)

func _solid(x: float, z: float, w: float, d: float, h: float) -> void:
	solids.append(AABB(Vector3(x - w * 0.5, 0, z - d * 0.5), Vector3(w, h, d)))

## Solid footprint of something turned by a quarter.
func _solid_at(f: Transform3D, w: float, d: float, h: float) -> void:
	var turned := absf(f.basis.x.z) > 0.7
	_solid(f.origin.x, f.origin.z, d if turned else w, w if turned else d, h)

func _paint(c: String, rough := 0.5, metal := 0.0) -> Dictionary:
	return kit.worn(Color(c), rough, metal, 0.0)

## Marks a spot where E does something. `picks` keeps only the menu entries that start with one of these.
func _station(x: float, z: float, label: String, picks: Array = []) -> void:
	stations.append({"pos": SPOT + Vector3(x, 0, z), "label": label, "picks": picks})
	var tube := kit.glow(accent, 1.8)
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 0.6) / 16.0
		kit.bar(Vector3(x + cos(a) * 0.8, 0.03, z + sin(a) * 0.8), Vector3(x + cos(b) * 0.8, 0.03, z + sin(b) * 0.8), 0.03, tube, Kit.GLOW, 4)

## What a scene needs to know about a bed: at is its middle on the floor with z towards the feet, top the height to
## lie on, w how wide the mattress is, cover the colour of the quilt, cam where the camera stands and looks, and side
## how far from the middle the sleeper lies.
func _sleeper(at: Transform3D, top: float, w: float, cover: String, cam: Array, side := 0.0) -> Dictionary:
	var quilt := Quilt.new(w + 0.16, MATTRESS + 0.1, PILLOW, Color(cover))
	add_child(quilt)
	quilt.transform = at.translated_local(Vector3(0, top, 0))
	return {"kind": "bed", "at": Transform3D(at.basis, at.origin + SPOT), "top": top, "pillow": PILLOW, "edge": w * 0.5, "cam": cam, "side": side, "quilt": quilt}

## Where the player showers: the spot under the water, the shower head and the camera. They face the camera first.
## `wide` is the radius of the head. `wet` are the tiles that glisten while the water runs.
func _shower(stand: Vector3, head: Vector3, cam: Vector3, wide := 0.2, wet := []) -> Dictionary:
	return {"kind": "shower", "stand": SPOT + stand, "head": SPOT + head, "view": SPOT + cam, "wide": wide, "wet": wet}

func _tiles(a: String, b: String, grout: String, tile: Vector2, bond := 0.5, veins := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TILE
	for e in [["glaze_a", Color(a)], ["glaze_b", Color(b)], ["grout", Color(grout)], ["size", tile], ["bond", bond], ["veins", veins], ["noise", kit.noise]]:
		m.set_shader_parameter(e[0], e[1])
	return m

## A sheet of clear glass in a slim metal frame, standing on height `y`, w along its local x.
func _pane(f: Transform3D, w: float, h: float, y := 0.0) -> void:
	if _clear == null:
		_clear = StandardMaterial3D.new()
		_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_clear.albedo_color = Color(0.78, 0.93, 0.92, 0.09)
		_clear.roughness = 0.2
		_clear.metallic_specular = 0.25
		_clear.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var sheet := M.add(self, q, _clear, Vector3.ZERO, false)
	sheet.transform = f.translated_local(Vector3(0, y + h * 0.5, 0))
	for s in [-0.5, 0.5]: # the cut edges are greener than the sheet
		kit.box(Vector3(0.025, h, 0.03), kit.glow(Color("8fd8cc"), 0.12), f.translated_local(Vector3(s * w, y + h * 0.5, 0)), Kit.STRUCTURE)
	kit.box(Vector3(w + 0.04, 0.05, 0.05), kit.steel, f.translated_local(Vector3(0, y + h, 0)), Kit.STRUCTURE)
	kit.box(Vector3(w + 0.04, 0.04, 0.05), kit.steel, f.translated_local(Vector3(0, y + 0.02, 0)), Kit.STRUCTURE)

## Pipe, mixer with two taps, hand shower on a hose and the big head. `f` is on the wall at floor height, z into the room.
func _fittings(f: Transform3D, high: float, out: float, wide: float, hand := true) -> void:
	var chrome := kit.worn(Color("c4c9ce"), 0.16, 0.95, 0.0)
	kit.bar(f * Vector3(0, 1.75, 0.09), f * Vector3(0, high + 0.14, 0.09), 0.032, chrome, Kit.STRUCTURE, 12)
	kit.bar(f * Vector3(0, high + 0.14, 0.09), f * Vector3(0, high + 0.14, out), 0.032, chrome, Kit.STRUCTURE, 12)
	kit.put(M.sphere(0.036), chrome, f.translated_local(Vector3(0, high + 0.14, 0.09)), Kit.STRUCTURE)
	kit.bar(f * Vector3(0, high + 0.14, out), f * Vector3(0, high + 0.03, out), 0.04, chrome, Kit.STRUCTURE, 12)
	var plate := f.translated_local(Vector3(0, high, out))
	kit.put(M.cylinder(wide * 0.8, wide, 0.03, 32), chrome, plate.translated_local(Vector3(0, 0.02, 0)), Kit.STRUCTURE)
	kit.put(M.cylinder(wide * 0.94, wide * 0.94, 0.012, 32), kit.dark, plate, Kit.STRUCTURE)
	for ring in 3: # nozzles
		for k in 6 + ring * 5:
			var a := TAU * k / (6 + ring * 5)
			kit.put(M.cylinder(0.008, 0.008, 0.012, 6), chrome, plate.translated_local(Vector3(cos(a), 0, sin(a)) * wide * (0.28 + ring * 0.27) + Vector3(0, -0.01, 0)), Kit.LITTER)
	for y in [2.3, high - 0.35]: # clamps
		kit.bar(f * Vector3(0, y, 0), f * Vector3(0, y, 0.1), 0.02, chrome, Kit.DETAIL, 8)
	# the mixer
	var side := Basis(Vector3.BACK, PI / 2)
	kit.put(M.cylinder(0.055, 0.055, 0.5, 16), chrome, f.translated_local(Vector3(0, 1.7, 0.12)) * Transform3D(side, Vector3.ZERO), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.put(M.cylinder(0.075, 0.075, 0.09, 16), chrome, f.translated_local(Vector3(s * 0.29, 1.7, 0.12)) * Transform3D(side, Vector3.ZERO), Kit.STRUCTURE)
		kit.put(M.cylinder(0.05, 0.05, 0.02, 16), kit.glow(Color("ff5a40") if s < 0.0 else Color("4aa0ff"), 0.9), f.translated_local(Vector3(s * 0.345, 1.7, 0.12)) * Transform3D(side, Vector3.ZERO), Kit.GLOW)
		kit.bar(f * Vector3(s * 0.17, 1.7, 0), f * Vector3(s * 0.17, 1.7, 0.1), 0.028, chrome, Kit.DETAIL, 8)
	if hand:
		var hook := Vector3(0.0, 2.55, 0.15)
		kit.box(Vector3(0.09, 0.08, 0.12), chrome, f.translated_local(hook))
		kit.bar(f * (hook + Vector3(0, -0.16, 0.03)), f * (hook + Vector3(0, 0.12, 0.1)), 0.024, chrome, Kit.DETAIL, 8)
		kit.put(M.cylinder(0.05, 0.085, 0.05, 16), chrome, f.translated_local(hook + Vector3(0, 0.15, 0.13)) * Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3.ZERO))
		var from := hook + Vector3(0, -0.16, 0.03)
		var to := Vector3(0.1, 1.66, 0.14)
		var last := from
		for k in range(1, 13): # the hose hangs in a loop
			var u := k / 12.0
			var p := from.lerp(to, u) + Vector3(0.2 * sin(u * PI), -0.62 * sin(u * PI), 0.03 * sin(u * PI))
			kit.bar(f * last, f * p, 0.016, chrome, Kit.DETAIL, 6)
			last = p

## A walk-in shower against a wall. `f` is on the wall in the middle of it, z into the room; w along the wall, d out of it.
## glass: which sides have a pane, "l" and "r", and "f" for half a front on the left. Returns what glistens when wet.
func _walk_in(f: Transform3D, w: float, d: float, high: float, wall: ShaderMaterial, floor_: ShaderMaterial, glass: String, step := 0.03) -> Array:
	kit.box(Vector3(w, step, d), floor_, f.translated_local(Vector3(0, step * 0.5, d * 0.5)), Kit.STRUCTURE)
	kit.box(Vector3(w, high, 0.08), wall, f.translated_local(Vector3(0, high * 0.5, 0.04)), Kit.STRUCTURE)
	var trim := kit.worn(Color("b0b4b8"), 0.3, 0.9, 0.0)
	kit.box(Vector3(w + 0.04, 0.05, 0.1), trim, f.translated_local(Vector3(0, high + 0.02, 0.05)), Kit.STRUCTURE)
	for s in [-0.5, 0.5]:
		kit.box(Vector3(0.03, high, 0.1), trim, f.translated_local(Vector3(s * w, high * 0.5, 0.05)), Kit.STRUCTURE)
	# a long drain at the foot of the wall
	kit.box(Vector3(w * 0.62, 0.012, 0.16), kit.steel, f.translated_local(Vector3(0, step + 0.004, 0.3)), Kit.STRUCTURE)
	for k in int(w * 0.62 / 0.07):
		kit.box(Vector3(0.022, 0.006, 0.11), kit.plastic, f.translated_local(Vector3((k + 0.5) * 0.07 - w * 0.31, step + 0.012, 0.3)), Kit.LITTER)
	for s in [["l", -0.5], ["r", 0.5]]:
		if s[0] in glass:
			var p := f.translated_local(Vector3(s[1] * w, 0, d * 0.5)) * Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
			_pane(p, d - 0.1, 3.5, step)
			_solid_at(p, d, 0.14, 3.6)
	if "f" in glass:
		var p := f.translated_local(Vector3(-w * 0.27, 0, d))
		_pane(p, w * 0.46, 3.5, step)
		_solid_at(p, w * 0.46, 0.14, 3.6)
	return [wall, floor_]

## A lit shelf let into the tiles, with bottles on it.
func _niche(f: Transform3D, x: float, y: float, w: float, light: Color) -> void:
	kit.box(Vector3(w, 0.5, 0.03), kit.dark, f.translated_local(Vector3(x, y, 0.085)), Kit.STRUCTURE)
	kit.box(Vector3(w - 0.08, 0.03, 0.02), kit.glow(light, 2.0), f.translated_local(Vector3(x, y + 0.21, 0.105)), Kit.GLOW)
	kit.box(Vector3(w, 0.03, 0.16), kit.steel, f.translated_local(Vector3(x, y - 0.24, 0.15)), Kit.STRUCTURE)
	var hues := ["e8e2d4", "2a8a80", "d8843a", "7a4a8a"]
	for k in int(w / 0.2):
		var tall := 0.2 + 0.07 * (k * 7 % 3)
		var at := f.translated_local(Vector3(x - w * 0.5 + 0.14 + k * 0.19, y - 0.225 + tall * 0.5, 0.16))
		kit.put(M.cylinder(0.045, 0.05, tall, 12), kit.worn(Color(hues[k % 4]), 0.25, 0.0, 0.0), at)
		kit.put(M.cylinder(0.018, 0.022, 0.05, 8), kit.dark, at.translated_local(Vector3(0, tall * 0.5 + 0.025, 0)))

## Towels on a rail.
func _towels(f: Transform3D, w: float, hues: Array) -> void:
	kit.bar(f * Vector3(-w * 0.5, 0, 0.14), f * Vector3(w * 0.5, 0, 0.14), 0.02, kit.steel, Kit.DETAIL, 8)
	for s in [-0.5, 0.5]:
		kit.bar(f * Vector3(s * w, 0, 0), f * Vector3(s * w, 0, 0.14), 0.02, kit.steel, Kit.DETAIL, 8)
	for k in hues.size():
		var each := w / hues.size()
		var long := 0.95 - 0.12 * (k % 2)
		kit.put(M.rounded_box(each * 0.8, long, 0.09, 0.04, 0.03), _paint(hues[k], 0.98), f.translated_local(Vector3((k + 0.5) * each - w * 0.5, 0.05 - long, 0.14)), Kit.STRUCTURE)

## A lit closet with clothes on a rail beside a mirror. The spot in front of it is where the player changes.
func _wardrobe(x: float, z: float, yaw: float, w: float, lean := 1.0) -> void:
	var f := _at(x, 0, z, yaw)
	var shell := _paint("2c2e36", 0.35, 0.4)
	kit.box(Vector3(w, 3.4, 0.08), shell, f.translated_local(Vector3(0, 1.7, -0.4)), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.box(Vector3(0.1, 3.4, 0.9), shell, f.translated_local(Vector3(s * (w * 0.5 - 0.05), 1.7, 0)), Kit.STRUCTURE)
		kit.box(Vector3(0.04, 3.2, 0.04), kit.glow(accent, 2.2), f.translated_local(Vector3(s * (w * 0.5 - 0.05), 1.7, 0.46)), Kit.GLOW)
	for y in [0.12, 3.35]:
		kit.box(Vector3(w, 0.16, 0.9), shell, f.translated_local(Vector3(0, y, 0)), Kit.STRUCTURE)
	kit.box(Vector3(w - 0.2, 0.04, 0.06), kit.glow(Color("fff0d8"), 2.6), f.translated_local(Vector3(0, 3.24, 0.3)), Kit.GLOW)
	kit.bar(f * Vector3(-w * 0.5, 2.85, 0), f * Vector3(w * 0.5, 2.85, 0), 0.035, kit.steel)
	var n := int((w - 0.3) / 0.2)
	for k in n:
		var hue: String = State.JACKETS.values()[k % State.JACKETS.size()]
		var long := [1.15, 1.35, 1.9, 1.05, 1.5][k % 5] as float
		var spot := f.translated_local(Vector3((k + 0.5) * (w - 0.3) / n - (w - 0.3) * 0.5, 2.7 - long * 0.5, 0))
		kit.put(M.rounded_box(0.11, long, 0.62, 0.05, 0.04), _paint(hue, 0.85), spot, Kit.STRUCTURE)
		kit.bar(spot.translated_local(Vector3(0, long * 0.5, 0)).origin, spot.translated_local(Vector3(0, long * 0.5 + 0.15, 0)).origin, 0.012, kit.steel)
	for k in int(w / 0.6):
		kit.put(M.rounded_box(0.17, 0.2, 0.42, 0.07, 0.05), kit.dark, f.translated_local(Vector3((k + 0.5) * 0.6 - w * 0.5 - 0.1, 0.3, 0.1)), Kit.STRUCTURE)
		kit.put(M.rounded_box(0.17, 0.2, 0.42, 0.07, 0.05), kit.dark, f.translated_local(Vector3((k + 0.5) * 0.6 - w * 0.5 + 0.12, 0.3, 0.1)), Kit.STRUCTURE)
	var l := f * Vector3(0.9, 3.0, 3.2) # on whoever stands there, not on the clothes behind
	_lamp(l.x, l.y, l.z, Color("fff0d8"), 1.6, 5.5)
	_solid_at(f, w, 0.95, 3.4)
	var stand := f * Vector3(0, 0, 1.45)
	_station(stand.x, stand.z, "Change clothes")
	stations[-1].stage = {"kind": "wardrobe", "at": Transform3D(f.basis, f.origin + SPOT), "stand": SPOT + stand, "lean": lean}

## A sleeping cabin under the floor, out of sight. Rooms that rent out beds cut to it.
func _cabin(theme: String) -> void:
	var y := -14.0
	var f := _at(0, y, 0)
	var wide := 2.6 if theme == "pod" else 6.4
	var tall := 2.5 if theme == "pod" else 4.2
	var walls := _paint("a8a090" if theme == "pod" else "4a1c34", 0.6)
	kit.box(Vector3(wide, 0.2, 4.4), walls, f.translated_local(Vector3(0, -0.1, 0)), Kit.STRUCTURE)
	kit.box(Vector3(wide, 0.2, 4.4), walls, f.translated_local(Vector3(0, tall + 0.1, 0)), Kit.STRUCTURE)
	kit.box(Vector3(wide, tall, 0.2), walls, f.translated_local(Vector3(0, tall * 0.5, -2.1)), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.box(Vector3(0.2, tall, 4.4), walls, f.translated_local(Vector3(s * (wide * 0.5 + 0.1), tall * 0.5, 0)), Kit.STRUCTURE)
		kit.box(Vector3(0.05, 0.05, 4.0), kit.glow(accent if theme == "pod" else Color("6ad0ff"), 1.6), f.translated_local(Vector3(s * (wide * 0.5 - 0.05), tall - 0.12, 0)), Kit.GLOW)
	var cover := "3a5a78" if theme == "pod" else "1a4a6a"
	_bed_on(f, 2.3)
	if theme == "pod":
		kit.box(Vector3(0.9, 0.5, 0.05), kit.glow(Color("80c8ff"), 0.8), f.translated_local(Vector3(0, 1.85, -1.96)), Kit.GLOW)
		kit.text("QUIET PLEASE", 0.13, kit.glow(Color("203040"), 0.4), f.translated_local(Vector3(0, 1.85, -1.93)))
	else: # the Deep Sea room, with its whales
		kit.box(Vector3(6.2, 2.5, 0.05), kit.glow(Color("0c4a78"), 0.6), f.translated_local(Vector3(0, 2.7, -1.97)), Kit.GLOW)
		for w in [[-1.7, 3.0, 1.0], [1.5, 2.4, 0.7], [0.4, 3.5, 0.4]]:
			var at := f.translated_local(Vector3(w[0], w[1], -1.93))
			var hide := kit.glow(Color("7ac8f0"), 1.0)
			kit.put(M.sphere(1.0), hide, at * Transform3D(Basis.from_scale(Vector3(0.85, 0.27, 0.05) * w[2]), Vector3.ZERO), Kit.GLOW)
			kit.put(M.sphere(1.0), hide, at.translated_local(Vector3(0.9, 0.12, 0) * w[2]) * Transform3D(Basis(Vector3.BACK, 0.5) * Basis.from_scale(Vector3(0.3, 0.08, 0.04) * w[2]), Vector3.ZERO), Kit.GLOW)
			kit.put(M.sphere(1.0), hide, at.translated_local(Vector3(-0.15, -0.28, 0) * w[2]) * Transform3D(Basis(Vector3.BACK, 0.9) * Basis.from_scale(Vector3(0.22, 0.07, 0.04) * w[2]), Vector3.ZERO), Kit.GLOW)
	_lamp(0, y + tall - 0.5, 0.6, Color("ffd8b0") if theme == "pod" else Color("a8d4ff"), 0.9 if theme == "pod" else 2.4, 8.0)
	cabin = _sleeper(f, 0.9, 2.3, cover, [Vector3(0.75, 2.15, 3.3) if theme == "pod" else Vector3(2.5, 2.7, 3.4), Vector3(0, 0.8, -0.5)])

func _lamp(x: float, y: float, z: float, c: Color, energy: float, reach: float) -> void:
	var o := OmniLight3D.new()
	o.position = Vector3(x, y, z)
	o.light_color = c
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 0.9
	o.shadow_enabled = _shadows < 2
	o.shadow_blur = 1.6
	o.light_size = 0.12
	_shadows += 1
	add_child(o)
	_lights.append(o)

## Strip light on the ceiling that really lights the room.
func _tube(x: float, z: float, long: float, c: Color, energy := 2.2) -> void:
	_b(x, size.y - 0.22, z, long + 0.2, 0.14, 0.42, kit.steel)
	kit.box(Vector3(long, 0.05, 0.28), kit.glow(c, 3.2), _at(x, size.y - 0.25, z), Kit.GLOW)
	_lamp(x, size.y - 0.8, z, c, energy, maxf(size.x, size.z) * 0.8)

## Shade on a cable.
func _pendant(x: float, y: float, z: float, c: Color, energy := 1.6, reach := 7.0) -> void:
	kit.bar(Vector3(x, y, z), Vector3(x, size.y, z), 0.015, kit.cable_mat)
	kit.put(M.cylinder(0.1, 0.42, 0.32, 18), kit.dark, _at(x, y, z), Kit.STRUCTURE)
	kit.put(M.sphere(0.13), kit.glow(c, 5), _at(x, y - 0.12, z), Kit.GLOW)
	_lamp(x, y - 0.4, z, c, energy, reach)

func _person(model: String, x: float, z: float, yaw: float, coat: Color, dance := false, doing := "") -> void:
	var p := Person.new()
	add_child(p)
	p.setup(model, coat, accent)
	p.position = Vector3(x, 0, z)
	p.rotation.y = yaw
	var one := {"node": p, "yaw": yaw, "dance": dance, "phase": _rng.randf() * TAU, "home": p.position, "met": false, "wave": 0.0, "doing": doing}
	_people.append(one)
	if dance:
		one.turn = _people.size() * 3
		one.ahead = 0.0
	else:
		p.act(doing)
		_solid(x, z, 0.8, 0.8, 2.9)
		one.space = solids[-1]

## Anyone but the worker in the safety vest, who belongs in the workshop and the warehouse.
func _anyone() -> String:
	return kit.pick(Person.CROWD.filter(func(m): return m != "crowd_e"))

func _coat() -> Color:
	return kit.pick([Color("4d46a0"), Color("8e3a6c"), Color("22707f"), Color("6e6a28"), Color("383c50"), Color("7a2a2a")])

func _counter(x: float, z: float, w: float, top: Dictionary, body: Dictionary, yaw := 0.0) -> void:
	var f := _at(x, 0, z, yaw)
	kit.box(Vector3(w, 1.55, 0.95), body, f.translated_local(Vector3(0, 0.775, 0)), Kit.STRUCTURE)
	kit.box(Vector3(w + 0.2, 0.1, 1.2), top, f.translated_local(Vector3(0, 1.6, 0)), Kit.STRUCTURE)
	for k in int(w / 1.2):
		kit.box(Vector3(0.05, 1.35, 0.04), kit.dark, f.translated_local(Vector3((k + 0.5) * 1.2 - w * 0.5, 0.75, 0.49)))
	kit.box(Vector3(w, 0.05, 0.05), kit.glow(accent, 1.8), f.translated_local(Vector3(0, 1.5, 0.56)), Kit.GLOW)
	kit.box(Vector3(w, 0.14, 0.06), kit.steel, f.translated_local(Vector3(0, 0.12, 0.5)))
	_solid_at(f, w + 0.2, 1.2, 1.7)

func _till(x: float, z: float) -> void:
	_b(x, 1.65, z, 0.6, 0.12, 0.5, kit.dark)
	kit.box(Vector3(0.6, 0.42, 0.05), kit.dark, _at(x, 2.0, z) * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3.ZERO))
	kit.box(Vector3(0.52, 0.34, 0.03), kit.glow(accent, 1.0), _at(x, 2.0, z - 0.03) * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3.ZERO), Kit.GLOW)

func _stool(x: float, z: float, seat: Dictionary) -> void:
	kit.put(M.cylinder(0.3, 0.3, 0.12, 16), seat, _at(x, 1.05, z), Kit.STRUCTURE)
	kit.bar(Vector3(x, 0, z), Vector3(x, 1.0, z), 0.045, kit.steel)
	kit.put(M.cylinder(0.24, 0.28, 0.05, 14), kit.steel, _at(x, 0.03, z))
	kit.put(M.torus(0.2, 0.24), kit.steel, _at(x, 0.42, z))

func _chair(x: float, z: float, yaw: float, seat: Dictionary) -> void:
	var f := _at(x, 0, z, yaw)
	kit.put(M.rounded_box(0.72, 0.1, 0.7, 0.08, 0.03), seat, f.translated_local(Vector3(0, 0.78, 0)), Kit.STRUCTURE)
	kit.box(Vector3(0.7, 0.8, 0.08), seat, f * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 1.3, -0.36)), Kit.STRUCTURE)
	for sx in [-0.3, 0.3]:
		for sz in [-0.3, 0.3]:
			kit.bar(f * Vector3(sx, 0, sz), f * Vector3(sx, 0.8, sz), 0.03, kit.steel, Kit.STRUCTURE, 5)

## Two seats side by side on a bench at a table, for an evening out: where they sit, a clear place to stand, and the camera.
func _booth(x: float, z: float, yaw: float, table: float, lean := 1.0) -> void:
	var f := _at(x, 0, z, yaw)
	f.origin += SPOT
	# a soft light on the faces
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffd9b8")
	glow.light_energy = 1.8
	glow.omni_range = 4.2
	glow.position = _at(x, 0, z, yaw) * Vector3(0.9 * lean, 2.9, 2.6)
	add_child(glow)
	# turned a little towards each other
	var seat := func(side: float) -> Transform3D:
		return f.translated_local(Vector3(side * 0.62, 0.07, 0.02)).rotated_local(Vector3.UP, -side * 0.38).translated_local(Vector3(0, 0, 0.9))
	booth = {"kind": "booth", "along": f.basis.x, "seats": [seat.call(-1.0), seat.call(1.0)],
		"floor": [f.translated_local(Vector3(-0.95, 0, 3.4)), f.translated_local(Vector3(0.95, 0, 3.4))],
		"table": f * Vector3(0, 0, table), "cam": [f * Vector3(0.9 * lean, 2.35, 4.2), f * Vector3(0, 1.5, 0.2)]}

## Someone who came along with the player. They stay until send_off.
func welcome(who: Node3D) -> void:
	add_child(who)
	_people.append({"node": who, "yaw": 0.0, "dance": false, "phase": 0.0, "home": Vector3.ZERO, "met": true, "wave": 0.0, "doing": "", "guest": true})

## Somebody who came along is gone at once, in the dark.
func dismiss(who: Node3D) -> void:
	_people = _people.filter(func(p): return p.node != who)
	who.queue_free()

## Lets a guest say goodbye and walk out of the door.
func send_off(who: Node3D) -> void:
	for p in _people:
		if p.node == who:
			p.going = 1.7

func _table(x: float, z: float, r := 0.75) -> void:
	kit.put(M.cylinder(r, r, 0.08, 24), kit.steel, _at(x, 1.28, z), Kit.STRUCTURE)
	kit.bar(Vector3(x, 0, z), Vector3(x, 1.25, z), 0.07, kit.dark, Kit.STRUCTURE, 8)
	kit.put(M.cylinder(0.36, 0.42, 0.06, 16), kit.dark, _at(x, 0.03, z))
	_solid(x, z, r * 1.6, r * 1.6, 1.4)

## Padded bench with a back, facing its local +z.
func _bench(x: float, z: float, yaw: float, w: float, pad: Dictionary) -> void:
	var f := _at(x, 0, z, yaw)
	kit.box(Vector3(w, 0.55, 0.9), kit.dark, f.translated_local(Vector3(0, 0.28, 0)), Kit.STRUCTURE)
	var n := maxi(1, roundi(w / 1.1))
	for k in n:
		var lx := (k + 0.5) * w / n - w * 0.5
		kit.put(M.rounded_box(w / n - 0.04, 0.24, 0.9, 0.1, 0.08), pad, f.translated_local(Vector3(lx, 0.55, 0.02)), Kit.STRUCTURE)
		kit.put(M.rounded_box(w / n - 0.04, 0.9, 0.24, 0.1, 0.08), pad, f.translated_local(Vector3(lx, 0.8, -0.42)), Kit.STRUCTURE)
	_solid_at(f, w, 1.1, 1.6)

## Shelving with stock on it. `style`: 0 packets, 1 bottles, 2 boxes, 3 mixed junk.
func _shelf(x: float, z: float, yaw: float, w: float, h: float, style: int, both := false) -> void:
	var f := _at(x, 0, z, yaw)
	var levels := int(h / 0.72)
	for s in [-0.5, 0.5]:
		kit.box(Vector3(0.07, h, 0.7), kit.steel, f.translated_local(Vector3(s * w, h * 0.5, 0)), Kit.STRUCTURE)
	kit.box(Vector3(w, h, 0.05), kit.dark, f.translated_local(Vector3(0, h * 0.5, 0.0 if both else -0.33)), Kit.STRUCTURE)
	var hues := [Color("a83a3a"), Color("c08a2c"), Color("3a7a8a"), Color("5a8a4a"), Color("8a4a80"), Color("b8b0a0"), Color("38406a")]
	for l in levels:
		var y := 0.12 + l * (h - 0.1) / levels
		kit.box(Vector3(w, 0.05, 0.7), kit.steel, f.translated_local(Vector3(0, y, 0)), Kit.STRUCTURE)
		for face in ([1.0, -1.0] if both else [1.0]):
			var lx := -w * 0.5 + 0.14
			var hue: Color = kit.pick(hues)
			while lx < w * 0.5 - 0.16:
				var iw := _rng.randf_range(0.14, 0.24) if style < 2 else _rng.randf_range(0.3, 0.6)
				if _rng.randf() < 0.1:
					hue = kit.pick(hues)
				if _rng.randf() < 0.86:
					var ih := _rng.randf_range(0.26, 0.5)
					var p := f.translated_local(Vector3(lx + iw * 0.5, y + 0.03 + ih * 0.5, face * 0.17))
					var skin := kit.worn(hue.lerp(Color.WHITE, _rng.randf() * 0.2), 0.4, 0.0, 0.0)
					if style == 1 or style == 3 and _rng.randf() < 0.3:
						kit.put(M.cylinder(iw * 0.2, iw * 0.42, ih, 8), skin, p, Kit.LITTER)
					else:
						kit.box(Vector3(iw * 0.9, ih, 0.24), kit.card if style == 2 else skin, p, Kit.LITTER)
				lx += iw + 0.02
	_solid_at(f, w, 0.8, h)

func _screen_desk(x: float, z: float, yaw: float, c: Color) -> void:
	var f := _at(x, 0, z, yaw)
	kit.box(Vector3(2.2, 0.08, 1.1), kit.steel, f.translated_local(Vector3(0, 1.28, 0)), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.box(Vector3(0.07, 1.25, 1.0), kit.dark, f.translated_local(Vector3(s * 1.05, 0.63, 0)), Kit.STRUCTURE)
	kit.box(Vector3(1.1, 0.7, 0.06), kit.dark, f.translated_local(Vector3(0, 1.85, -0.25)), Kit.STRUCTURE)
	kit.box(Vector3(1.0, 0.6, 0.02), kit.glow(c, 0.8), f.translated_local(Vector3(0, 1.85, -0.21)), Kit.GLOW)
	for k in 5: # lines of text
		kit.box(Vector3(_rng.randf_range(0.2, 0.75), 0.03, 0.01), kit.glow(c.lerp(Color.WHITE, 0.6), 1.8), f.translated_local(Vector3(-0.06, 2.06 - k * 0.1, -0.195)), Kit.GLOW)
	kit.box(Vector3(0.12, 0.25, 0.12), kit.dark, f.translated_local(Vector3(0, 1.4, -0.27)))
	kit.box(Vector3(0.75, 0.04, 0.26), kit.dark, f.translated_local(Vector3(0, 1.34, 0.2)))
	_solid_at(f, 2.2, 1.1, 1.4)

func _rack(x: float, z: float, yaw: float) -> void:
	var f := _at(x, 0, z, yaw)
	kit.box(Vector3(1.1, 3.6, 1.1), kit.dark, f.translated_local(Vector3(0, 1.8, 0)), Kit.STRUCTURE)
	for k in 14:
		var y := 0.3 + k * 0.23
		kit.box(Vector3(0.98, 0.18, 0.03), kit.steel if k % 5 == 0 else kit.plastic, f.translated_local(Vector3(0, y, 0.56)))
		for d in 4:
			if _rng.randf() < 0.65:
				kit.box(Vector3(0.05, 0.035, 0.02), kit.glow(accent if _rng.randf() < 0.75 else Color("ff9a30"), 3.5), f.translated_local(Vector3(-0.4 + d * 0.11 + _rng.randf() * 0.3, y, 0.585)), Kit.GLOW)
	_solid_at(f, 1.1, 1.1, 3.6)

## How long a mattress is. People here are 3 metres tall and lie with their hips a little above the middle, so that there is a
## hand's width beyond the head and the feet. tests/beds.gd checks it for both bodies.
const MATTRESS := 3.75
const PILLOW := -1.235 # where a head comes to lie, z from the middle

func _bed(x: float, z: float, yaw: float, w: float, cover: Dictionary) -> void:
	var f := _at(x, 0, z, yaw)
	_bed_on(f, w)
	kit.put(M.cushion(w + 0.1, 0.36, 2.75, 0.2), cover, f.translated_local(Vector3(0, 0.62, 0.53)), Kit.STRUCTURE)
	_solid_at(f, w + 0.15, MATTRESS + 0.2, 1.0)

## A bed without its cover. top: the height somebody lies at. pillows: where along x.
func _bed_on(f: Transform3D, w: float, top := 0.9, pillows := [0.0], sheet := SHEET) -> void:
	kit.box(Vector3(w + 0.15, top - 0.37, MATTRESS + 0.2), kit.dark, f.translated_local(Vector3(0, (top - 0.37) * 0.5, 0)), Kit.STRUCTURE)
	kit.put(M.cushion(w, 0.4, MATTRESS, 0.16), _paint(sheet, 0.95), f.translated_local(Vector3(0, top - 0.43, 0)), Kit.STRUCTURE)
	for x in pillows:
		kit.put(M.cushion(minf(1.6, w - 0.2) if pillows.size() == 1 else 1.55, 0.34, 0.95, 0.5, 0.1), _paint("cfc8bc", 0.95), f.translated_local(Vector3(x, top - 0.07, PILLOW - 0.06)), Kit.STRUCTURE)

func _plant(x: float, z: float, h := 2.0) -> void:
	kit.put(M.cylinder(0.4, 0.3, 0.7, 16), kit.dark, _at(x, 0.35, z), Kit.STRUCTURE)
	_leaves(Vector3(x, 0.7, z), h, 14, _paint("2f6a3a", 0.7))
	_solid(x, z, 0.7, 0.7, 1.5)

func _leaves(p: Vector3, h: float, n: int, skin: Dictionary) -> void:
	for i in n:
		var a := _rng.randf() * TAU
		var lean := _rng.randf_range(0.15, 0.8)
		var long := h * _rng.randf_range(0.5, 1.0)
		var f := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean), p)
		kit.box(Vector3(0.05 + h * 0.035, long * 0.5, 0.012), skin, f.translated_local(Vector3(0, long * 0.25, 0)))
		kit.box(Vector3(0.03 + h * 0.025, long * 0.5, 0.012), skin, f * Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, long * 0.5, 0)).translated_local(Vector3(0, long * 0.22, 0)))

func _crate(x: float, z: float, s: float, y := 0.0) -> void:
	_b(x, y, z, s, s, s, kit.card if _rng.randf() < 0.4 else kit.rusty)
	for e in [-0.5, 0.5]:
		_b(x + e * s, y, z, 0.08, s, s + 0.06, kit.dark)
	if y == 0.0:
		_solid(x, z, s, s, s)

func _pipes(z: float) -> void:
	for k in 3:
		kit.bar(Vector3(-size.x * 0.5, size.y - 0.4 - k * 0.1, z + k * 0.32), Vector3(size.x * 0.5, size.y - 0.4 - k * 0.1, z + k * 0.32), 0.07 + k * 0.03, [kit.pipe, kit.rusty, kit.steel][k], Kit.STRUCTURE, 8)

func _duct(x: float) -> void:
	_b(x, size.y - 0.85, 0, 0.8, 0.6, size.z, kit.steel)
	for k in int(size.z / 2.4):
		_b(x, size.y - 0.9, -size.z * 0.5 + 1.2 + k * 2.4, 0.9, 0.7, 0.08, kit.dark)

func _rug(x: float, z: float, w: float, d: float, c: String) -> void:
	_b(x, 0.0, z, w, 0.014, d, _paint(c, 1.0)) # thin, so that shoes stand on it and not in it
	_b(x, 0.0, z, w - 0.3, 0.02, d - 0.3, kit.worn(Color(c).lightened(0.12), 1.0, 0.0, 0.0))

## Frame on an inside wall: x along it, y up, z into the room. 0 back, 1 left, 2 front, 3 right.
func _wall(side: int) -> Transform3D:
	var b := Basis(Vector3.UP, [0.0, PI / 2, PI, -PI / 2][side])
	return Transform3D(b, -b.z * (size.z if side % 2 == 0 else size.x) * 0.5)

func _sign(side: int, lx: float, y: float, s: String, h: float, c: Color) -> void:
	kit.text(s, h, kit.glow(c, 2.0), _wall(side).translated_local(Vector3(lx, y, 0.1)))

## Real openings in the walls of a room, by side: middle along the wall, width, lower and upper edge. See _glazing.
const GLASS := {"loft": {0: [0.0, 35.2, 0.14, 7.7], 1: [8.75, 11.1, 0.14, 7.7], 3: [-7.4, 14.4, 0.14, 7.7]}}

## Tall panes in slim frames before an opening, with the real thing outside.
func _glazing(side: int, panes: int) -> void:
	var gap: Array = GLASS[kind][side]
	var f := _wall(side).translated_local(Vector3(gap[0], (gap[2] + gap[3]) * 0.5, 0))
	var w: float = gap[1]
	var h: float = gap[3] - gap[2]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for c in [Vector2(-0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5)]:
		st.set_normal(Vector3.BACK)
		st.set_uv2(Vector2(c.x * w + side * 50.0, c.y * h)) # in metres, for the drops
		st.add_vertex(Vector3(c.x * w, c.y * h, -0.05))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/skyline_glass.gdshader")
	M.add(self, st.commit(), m, f.origin, false).basis = f.basis
	for y in [-0.5, 0.5]:
		kit.box(Vector3(w + 0.1, 0.1, 0.22), kit.dark, f.translated_local(Vector3(0, y * h, 0)), Kit.STRUCTURE)
	for k in panes + 1:
		kit.box(Vector3(0.09, h, 0.2), kit.dark, f.translated_local(Vector3((float(k) / panes - 0.5) * w, 0, 0)), Kit.STRUCTURE)

func _window(side: int, lx: float, y: float, w: float, h: float, storeys := 4.0, sky := 1.0) -> void:
	var f := _wall(side).translated_local(Vector3(lx, y, 0.03))
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var m := ShaderMaterial.new()
	m.shader = WINDOW
	m.set_shader_parameter("height", storeys * 3.0)
	m.set_shader_parameter("sky", sky)
	var pane := M.add(self, q, m, f.origin, false)
	pane.basis = f.basis
	for e in [-0.5, 0.5]:
		kit.box(Vector3(0.12, h + 0.2, 0.2), kit.dark, f.translated_local(Vector3(e * w, 0, 0.04)), Kit.STRUCTURE)
		kit.box(Vector3(w + 0.2, 0.12, 0.24), kit.dark, f.translated_local(Vector3(0, e * h, 0.04)), Kit.STRUCTURE)
	for k in range(1, int(w / 2.6) + 1):
		kit.box(Vector3(0.07, h, 0.12), kit.dark, f.translated_local(Vector3(k * w / (int(w / 2.6) + 1) - w * 0.5, 0, 0.03)), Kit.STRUCTURE)
	var glow := OmniLight3D.new()
	glow.position = f * Vector3(0, 0, 1.0)
	glow.light_color = Color("ff7a9a")
	glow.light_energy = 0.5
	glow.omni_range = 5.0
	add_child(glow)

# ---------- shell ----------
func _shell(p: Array, noise: Texture2D, normal: Texture2D) -> void:
	var m := ShaderMaterial.new()
	m.shader = ROOM
	for e in [["wall_kind", p[3]], ["floor_kind", p[4]], ["wall_a", Color(p[5])], ["wall_b", Color(p[6])], ["floor_a", Color(p[7])], ["floor_b", Color(p[8])], ["grime", p[9]], ["noise", noise], ["grain_normal", normal]]:
		m.set_shader_parameter(e[0], e[1])
	var plane := func(w: float, h: float, xf: Transform3D) -> void:
		var q := QuadMesh.new()
		q.size = Vector2(w, h)
		var mi := M.add(self, q, m, xf.origin)
		mi.basis = xf.basis
	for side in 4:
		var long := size.x if side % 2 == 0 else size.z
		var gap: Array = GLASS.get(kind, {}).get(side, []) # where one looks out: middle, width, from, to
		if gap.is_empty():
			plane.call(long, size.y, _wall(side).translated_local(Vector3(0, size.y * 0.5, 0)))
			continue
		var left: float = gap[0] - gap[1] * 0.5 + long * 0.5
		var right: float = long * 0.5 - gap[0] - gap[1] * 0.5
		plane.call(left, size.y, _wall(side).translated_local(Vector3((left - long) * 0.5, size.y * 0.5, 0)))
		plane.call(right, size.y, _wall(side).translated_local(Vector3((long - right) * 0.5, size.y * 0.5, 0)))
		plane.call(gap[1], gap[2], _wall(side).translated_local(Vector3(gap[0], gap[2] * 0.5, 0)))
		plane.call(gap[1], size.y - gap[3], _wall(side).translated_local(Vector3(gap[0], (size.y + gap[3]) * 0.5, 0)))
	plane.call(size.x, size.z, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO))
	plane.call(size.x, size.z, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, size.y, 0)))
	for side in 4: # skirting and a strip along the ceiling
		var f := _wall(side)
		var long := size.x if side % 2 == 0 else size.z
		kit.box(Vector3(long, 0.25, 0.08), kit.dark, f.translated_local(Vector3(0, 0.125, 0.04)), Kit.STRUCTURE)
		kit.box(Vector3(long, 0.18, 0.16), kit.dark, f.translated_local(Vector3(0, size.y - 0.09, 0.08)), Kit.STRUCTURE)

func _door() -> void:
	var f := _wall(2)
	kit.box(Vector3(3.0, 3.9, 0.12), kit.dark, f.translated_local(Vector3(0, 1.95, 0.05)), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.box(Vector3(1.15, 3.4, 0.08), kit.steel, f.translated_local(Vector3(s * 0.62, 1.75, 0.12)), Kit.STRUCTURE)
		kit.box(Vector3(0.7, 1.1, 0.03), kit.glass, f.translated_local(Vector3(s * 0.62, 2.5, 0.17)), Kit.STRUCTURE)
		kit.box(Vector3(0.06, 0.7, 0.1), kit.dark, f.translated_local(Vector3(s * 0.16, 1.6, 0.2)))
	kit.box(Vector3(1.0, 0.34, 0.08), kit.dark, f.translated_local(Vector3(0, 4.15, 0.08)))
	kit.text("EXIT" if kind != "cloister" else "HALL", 0.26, kit.glow(Color("40ff90"), 2.2), f.translated_local(Vector3(0, 4.15, 0.15)))
	_b(way_out.x, 0.0, way_out.z, 2.4, 0.03, 1.3, kit.dark)

func _reflect() -> void:
	var r := ReflectionProbe.new()
	r.position = Vector3(0, size.y * 0.5, 0)
	r.size = size + Vector3(0.4, 0.4, 0.4)
	r.interior = true
	r.box_projection = true
	r.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	r.update_mode = ReflectionProbe.UPDATE_ONCE
	r.intensity = 0.8
	add_child(r)

# ---------- the nine venues ----------
func _home() -> void:
	_tube(0.6, 0.5, 2.0, Color("ffd2a0"), 1.6)
	# sleeping pod in the back corner
	_b(-2.9, 0, -2.5, 3.4, 0.6, 3.96, kit.dark)
	_bed_on(_at(-2.9, 0, -2.5), 3.0, 1.1)
	_b(-2.9, 2.7, -2.5, 3.5, 0.25, 4.0, kit.steel)
	kit.box(Vector3(3.3, 0.05, 0.06), kit.glow(accent, 2.4), _at(-2.9, 2.66, -0.53), Kit.GLOW)
	_b(-4.55, 0.7, -2.5, 0.1, 2.0, 3.96, kit.steel)
	_lamp(-2.9, 2.3, -2.6, accent, 0.8, 4.0)
	_solid(-2.9, -2.5, 3.5, 4.0, 1.0)
	_station(-0.3, -2.4, "Lie down", ["Sleep", "Power nap"])
	stations[-1].stage = _sleeper(_at(-2.9, 0, -2.5), 1.1, 3.0, "6a2f48", [Vector3(3.4, 2.9, 3.1), Vector3(0.2, 1.3, -0.3)])
	_wardrobe(3.25, 4.0, PI, 2.2)
	# shower stall in the other back corner
	var stall := _at(3.45, 0, -4.44)
	var small := _tiles("3f7f80", "336a70", "8a9494", Vector2(0.24, 0.24), 0.0)
	var mosaic := _tiles("2c3a40", "3a4a50", "7a8484", Vector2(0.11, 0.11), 0.0)
	var wet := _walk_in(stall, 2.5, 2.1, 3.7, small, mosaic, "l", 0.15)
	kit.box(Vector3(0.08, 3.7, 2.16), small, _at(4.67, 1.85, -3.36), Kit.STRUCTURE)
	_fittings(stall.translated_local(Vector3(0, 0, 0.08)), 3.35, 0.72, 0.2)
	_niche(stall, 0.72, 2.1, 0.6, Color("9fe8ff"))
	kit.box(Vector3(2.4, 0.05, 0.05), kit.glow(Color("9fe8ff"), 2.2), stall.translated_local(Vector3(0, 3.78, 0.12)), Kit.GLOW)
	_lamp(3.4, 3.5, -3.1, Color("c0e8ff"), 0.9, 4.5)
	_solid(3.4, -3.4, 2.5, 2.1, 1.0)
	_station(3.2, -1.5, "Use the shower", ["Vapor shower"])
	stations[-1].stage = _shower(Vector3(3.45, 0.15, -3.62), Vector3(3.45, 3.35, -3.64), Vector3(3.3, 2.3, 0.35), 0.2, wet)
	# kitchen strip
	_counter(4.05, 0.45, 2.4, kit.steel, _paint("5a5f66"), -PI / 2)
	_b(4.2, 1.65, 0.0, 0.7, 0.9, 0.8, kit.dark)
	kit.box(Vector3(0.03, 0.5, 0.5), kit.glow(Color("ff9a40"), 1.2), _at(3.84, 2.15, 0.0), Kit.GLOW)
	_shelf(4.45, 0.6, -PI / 2, 2.4, 0.8, 1)
	solids.pop_back()
	_station(2.6, 0.45, "Get something to eat", ["Eat nutrient"])
	stations[-1].stage = {"kind": "solo", "look": SPOT + Vector3(4.6, 0, 0.45)}
	# rent panel by the door, a narrow window, and everything they own
	var panel := _wall(1).translated_local(Vector3(-2.2, 2.0, 0.1))
	kit.box(Vector3(1.1, 1.4, 0.14), kit.dark, panel)
	kit.box(Vector3(0.95, 1.0, 0.03), kit.glow(Color("ff5040"), 0.8), panel.translated_local(Vector3(0, 0.1, 0.08)), Kit.GLOW)
	kit.text("RENT", 0.24, kit.glow(Color("ffe0d0"), 2.4), panel.translated_local(Vector3(0, 0.3, 0.11)))
	_station(-3.4, 2.3, "Check the rent panel", ["Pay rent"])
	_window(0, 0.55, 2.4, 2.4, 2.2, 5.0)
	kit.posters(_wall(3).translated_local(Vector3(2.9, 0.3, 0)))
	kit.boxes(-3.9, 0.4, 3)
	_rug(0.6, 1.0, 3.0, 2.4, "3a2a4a")

func _noodle() -> void:
	# kitchen behind a long counter
	_counter(-1.0, -2.4, 9.5, _paint("7a4a2c", 0.3), _paint("6a241c"))
	for k in 6:
		_stool(-4.9 + k * 1.55, -0.9, kit.tarp)
	_b(-1.0, 0, -5.9, 9.0, 1.5, 1.1, kit.steel)
	_solid(-1.0, -5.9, 9.0, 1.1, 1.6)
	for k in 4:
		kit.put(M.cylinder(0.5, 0.42, 0.7, 18), kit.steel, _at(-4.2 + k * 1.9, 1.85, -5.8), Kit.STRUCTURE)
		kit.put(M.cylinder(0.55, 0.55, 0.05, 18), kit.glow(Color("ff5a20"), 1.6), _at(-4.2 + k * 1.9, 1.5, -5.8), Kit.GLOW)
		if k % 2 == 0:
			kit.steam(Vector3(-4.2 + k * 1.9, 2.1, -5.7), 2.6)
	_b(-1.0, 3.3, -5.7, 9.0, 0.9, 1.5, kit.steel)
	_person("crowd_d", -1.5, -4.0, 0.0, Color("b85a20"))
	for k in 6:
		kit.put(M.cylinder(0.24, 0.15, 0.2, 14), _paint("b8a890", 0.3), _at(-4.8 + k * 1.5, 1.75, -2.2), Kit.LITTER)
	_station(1.4, -1.1, "Order at the counter")
	# menu boards and lanterns
	for k in 3:
		kit.box(Vector3(2.4, 0.9, 0.08), kit.dark, _at(-4.2 + k * 3.1, 3.7, -2.6), Kit.STRUCTURE)
		kit.text(["RAMEN 18", "DELUXE 45", "อาหาร"][k], 0.36, kit.glow([Color("ffc04d"), Color("ff5a3d"), Color("35f2e0")][k], 2.0), _at(-4.2 + k * 3.1, 3.7, -2.53))
	for k in 5:
		kit.put(M.sphere(0.24), kit.glow(Color("ff5030"), 0.7), _at(-5.6 + k * 2.8, 4.2, 1.2), Kit.GLOW)
		kit.bar(Vector3(-5.6 + k * 2.8, 4.4, 1.2), Vector3(-5.6 + k * 2.8, size.y, 1.2), 0.012, kit.cable_mat)
	_lamp(-3.0, 3.3, 1.2, Color("ff7a40"), 1.8, 9.0)
	_lamp(3.6, 3.3, 1.4, Color("ff7a40"), 1.8, 9.0)
	_lamp(-1.0, 4.2, -4.2, Color("fff0d0"), 1.8, 8.0)
	# booths along the side
	for k in 2:
		_bench(6.4, -1.6 + k * 3.6, -PI / 2, 2.6, kit.tarp)
		_table(4.9, -1.6 + k * 3.6, 0.7)
	_table(-5.0, 2.6)
	_chair(-6.3, 2.6, PI / 2, kit.rusty)
	_chair(-3.8, 2.6, -PI / 2, kit.rusty)
	_person("crowd_b", -4.9, 4.3, 2.6, _coat())
	_window(1, 0.5, 2.8, 4.0, 2.2, 1.0)
	_sign(3, 3.2, 3.6, "24/7", 0.8, accent)

func _corp() -> void:
	_wire_table(8.5, 5.2, _city, "H")
	# reception under the eye
	_counter(0, -3.2, 6.0, _paint("d0d6dc", 0.15), _paint("30363e", 0.3, 0.4))
	_person("crowd_c", 0, -4.6, 0.0, Color("30343c"))
	kit.screen(_wall(0).translated_local(Vector3(0, 3.6, -0.1)), 4.4, 4.2, 0)
	for s in [-1.0, 1.0]:
		_sign(0, s * 5.8, 4.6, "HELIX", 0.8, accent)
		for k in 2: # columns with a line of light
			var x: float = s * 6.0
			var z := -1.0 + k * 5.0
			_b(x, 0, z, 0.9, size.y, 0.9, _paint("8a9098", 0.25, 0.3))
			kit.box(Vector3(0.06, size.y - 0.6, 0.02), kit.glow(accent, 2.2), _at(x, size.y * 0.5, z + 0.46), Kit.GLOW)
			_solid(x, z, 0.9, 0.9, size.y)
	_station(0, -1.7, "Ask about night courses", ["Take a night"])
	# rows of identical desks
	for r in 3:
		_screen_desk(8.6, -5.6 + r * 3.2, -PI / 2, Color("7fd4ff"))
		_chair(7.2, -5.6 + r * 3.2, PI / 2, kit.dark)
		_screen_desk(-8.6, -5.6 + r * 3.2, PI / 2, Color("7fd4ff"))
		_chair(-7.2, -5.6 + r * 3.2, -PI / 2, kit.dark)
	_person("crowd_e", -7.3, 3.4, 0.6, Color("40444c"))
	_station(6.4, -2.4, "Sit down at your desk", ["Work an 8"])
	_bench(4.0, 6.2, PI, 3.4, _paint("3c424a"))
	_plant(6.6, 6.6)
	_plant(-6.6, 6.6)
	_tube(-4.0, 0.5, 5.0, Color("dceaff"), 2.2)
	_tube(4.0, 0.5, 5.0, Color("dceaff"), 2.2)
	_tube(0, 5.0, 5.0, Color("dceaff"), 1.4)
	_window(1, -4.6, 3.4, 5.5, 4.2, 2.0)
	_window(3, 4.6, 3.4, 5.5, 4.2, 2.0)
	kit.camera_(_wall(0).translated_local(Vector3(9.0, 0, 0)), 5.4)
	kit.camera_(_wall(0).translated_local(Vector3(-9.0, 0, 0)), 5.4)

func _club(night: bool) -> void:
	_wire_table(-7.5, 6.9, _city, "R", 0.0)
	# lit dance floor
	for i in 6:
		for j in 5:
			var c: Color = [Color("ff3d8b"), Color("8d7bff"), Color("35f2e0")][(i + j * 2) % 3]
			_b(-3.75 + i * 1.5, 0.0, -2.9 + j * 1.5, 1.42, 0.06, 1.42, kit.dark)
			kit.box(Vector3(1.3, 0.02, 1.3), kit.glow(c, (0.9 if (i + j) % 2 else 0.35) if night else 0.05), _at(-3.75 + i * 1.5, 0.075, -2.9 + j * 1.5), Kit.GLOW)
	# booth and speaker stacks
	_b(0, 0, -7.0, 6.5, 0.7, 2.4, kit.dark)
	_b(0, 0.7, -6.4, 3.4, 1.5, 0.9, kit.steel)
	kit.text("AFTERGLOW", 0.5, kit.glow(accent, 2.6 if night else 0.3), _at(0, 1.45, -5.9))
	for s in [-1.0, 1.0]:
		kit.put(M.cylinder(0.36, 0.36, 0.05, 24), kit.plastic, _at(s * 0.95, 2.24, -6.4), Kit.STRUCTURE)
		for k in 3:
			_b(s * 5.0, k * 1.35, -7.0, 1.6, 1.3, 1.3, kit.plastic)
			kit.put(M.cylinder(0.52, 0.46, 0.06, 24), kit.dark, _at(s * 5.0, 0.65 + k * 1.35, -6.33) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Kit.STRUCTURE)
			kit.put(M.torus(0.5, 0.58), kit.glow(accent, 1.2 if night else 0.1), _at(s * 5.0, 0.65 + k * 1.35, -6.31) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Kit.GLOW)
	_solid(0, -7.2, 12.0, 2.6, 2.4)
	# bar down one side
	_counter(7.6, 0.5, 8.0, _paint("201828", 0.1, 0.4), _paint("241c30"), -PI / 2)
	_shelf(10.0, 0.5, -PI / 2, 7.0, 3.6, 1)
	kit.box(Vector3(0.05, 0.06, 7.0), kit.glow(Color("8d7bff"), 2.4), _at(9.6, 3.8, 0.5), Kit.GLOW)
	for k in 5:
		_stool(6.2, -2.4 + k * 1.4, kit.tarp)
	for k in 3:
		_bench(-9.6, -4.0 + k * 3.6, PI / 2, 3.0, _paint("5a1c44", 0.7))
		_table(-7.8, -4.0 + k * 3.6, 0.6)
	_station(0, 0.2, "Dance", ["Dance"])
	_station(5.4, 4.0, "Work the room", ["Work the room"])
	if night:
		_person("crowd_a", 0, -7.7, 0.0, Color("202028"), true)
		_people[-1].booth = true
		# three pairs face to face, and one more with their back to the booth
		for pair in [[Vector2(-3.5, -2.3), Vector2(-2.0, -1.3)], [Vector2(1.9, -2.5), Vector2(3.4, -1.4)], [Vector2(-3.1, 1.3), Vector2(-1.9, 2.6)]]:
			for k in 2:
				var to: Vector2 = pair[1 - k] - pair[k]
				_person(_anyone(), pair[k].x, pair[k].y, atan2(to.x, to.y), _coat(), true)
				_people[-1].turn = _people.size() / 2 * 3 # both dance the same
				_people[-1].ahead = 2.0 * k
		_person(_anyone(), 3.9, 0.7, -2.0, _coat(), true)
		_person("crowd_f", 8.9, 0.5, -PI / 2, Color("8e3a6c"))
		_person(_anyone(), 4.6, 6.2, -2.5, _coat())
		for p in [Vector3(-4, 5, -3), Vector3(4, 5, -3), Vector3(0, 5, 2)]:
			_lamp(p.x, p.y, p.z, accent, 3.0, 11.0)
			var cone := M.add(self, M.cylinder(0.1, 1.6, 4.6), _haze(), p - Vector3(0, 2.1, 0), false)
			_spin.append({"node": cone, "speed": 1.0})
			cone.rotation = Vector3(0.35, 0, 0.3)
		_lamp(7.0, 4.0, 0.5, Color("8d7bff"), 1.4, 8.0)
	else:
		# chairs up, work lights on
		_lamp(0, 5.2, 0, Color("ffe8d0"), 1.6, 15.0)
		_lamp(6.0, 4.6, 2.0, Color("ffe8d0"), 1.0, 9.0)
	for k in 4: # lighting truss
		kit.bar(Vector3(-6, size.y - 0.8, -3.0 + k * 0.35), Vector3(6, size.y - 0.8, -3.0 + k * 0.35), 0.05, kit.steel, Kit.STRUCTURE)

func _haze() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(accent, 0.02)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _ripper() -> void:
	_wire_table(-3.9, 3.6, _city, "C", 0.0)
	# operating chair under a ring lamp
	_rug(0, -1.6, 3.6, 4.2, "28403c")
	_b(0, 0, -1.8, 0.8, 0.8, 1.6, kit.steel)
	kit.put(M.rounded_box(1.3, 0.25, 2.0, 0.2, 0.1), kit.tarp, _at(0, 0.8, -1.5), Kit.STRUCTURE)
	kit.put(M.rounded_box(1.25, 0.25, 1.7, 0.2, 0.1), kit.tarp, _at(0, 1.25, -3.0) * Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3.ZERO), Kit.STRUCTURE)
	_solid(0, -2.0, 1.5, 3.4, 1.5)
	kit.put(M.torus(0.55, 0.75), kit.glow(Color("e8fff8"), 4.0), _at(0, 3.7, -2.0), Kit.GLOW)
	kit.bar(Vector3(0, 3.8, -2.0), Vector3(0, size.y, -2.0), 0.06, kit.steel, Kit.STRUCTURE)
	_lamp(0, 3.4, -2.0, Color("e0fff4"), 2.6, 9.0)
	for s in [-1.0, 1.0]: # robot arms waiting over the chair
		var a := Vector3(s * 1.9, 0, -3.2)
		var b := a + Vector3(0, 2.6, 0)
		var c := Vector3(s * 1.0, 3.1, -2.4)
		kit.put(M.cylinder(0.32, 0.42, 0.4, 16), kit.dark, _at(a.x, 0.2, a.z), Kit.STRUCTURE)
		kit.bar(a, b, 0.12, kit.steel, Kit.STRUCTURE, 10)
		kit.bar(b, c, 0.09, kit.steel, Kit.STRUCTURE, 10)
		kit.bar(c, Vector3(s * 0.45, 2.2, -2.0), 0.05, kit.steel, Kit.STRUCTURE, 8)
		for j in [b, c]:
			kit.put(M.sphere(0.17), kit.dark, _at(j.x, j.y, j.z), Kit.STRUCTURE)
		_solid(a.x, a.z, 0.7, 0.7, 1.0)
	_person("crowd_c", 2.4, -0.9, -PI / 2, Color("b0b8b4"))
	_station(-1.8, -0.9, "Choose an implant")
	# spare limbs in tanks along the back wall
	for k in 5:
		var x := -4.8 + k * 1.3
		kit.put(M.cylinder(0.42, 0.42, 0.35, 18), kit.dark, _at(x, 1.7, -5.3), Kit.STRUCTURE)
		kit.put(M.cylinder(0.36, 0.36, 1.5, 18), kit.glow(Color("38e0b0"), 0.45), _at(x, 2.6, -5.3), Kit.GLOW)
		kit.put(M.capsule(0.12, 1.1), _paint("c0907a", 0.5) if k % 2 else kit.steel, _at(x + 0.05, 2.6, -4.98), Kit.STRUCTURE)
		kit.put(M.cylinder(0.42, 0.42, 0.2, 18), kit.dark, _at(x, 3.4, -5.3), Kit.STRUCTURE)
	_b(-2.2, 0, -5.3, 7.0, 1.5, 1.1, kit.steel)
	_solid(-2.2, -5.3, 7.0, 1.1, 3.5)
	_lamp(-2.0, 2.8, -4.2, Color("38e0b0"), 1.0, 5.0)
	_shelf(4.6, -5.4, 0, 3.6, 3.4, 1)
	_screen_desk(5.6, -1.8, -PI / 2, Color("8d7bff"))
	_shelf(-6.5, 0.6, PI / 2, 3.6, 3.0, 3)
	_bench(5.9, 3.4, -PI / 2, 3.0, kit.green)
	kit.posters(_wall(1).translated_local(Vector3(-3.9, 0.4, 0)))
	_tube(0, 3.2, 2.4, Color("d8fff0"), 1.0)
	_sign(3, -0.2, 3.7, "RIPPERDOC", 0.55, accent)
	_pipes(-3.6)

func _den() -> void:
	for k in 5:
		_rack(-5.6 + k * 1.25, -5.8, 0)
	for k in 4:
		_rack(-6.3, -3.4 + k * 1.3, PI / 2)
	# three deck chairs with hanging rigs
	for k in 3:
		var x: float = [-2.4, 1.0, 4.4][k]
		var z := -2.2
		kit.put(M.rounded_box(1.2, 0.28, 1.6, 0.2, 0.1), kit.plastic, _at(x, 0.7, z), Kit.STRUCTURE)
		kit.put(M.rounded_box(1.2, 0.28, 1.8, 0.2, 0.1), kit.plastic, _at(x, 1.15, z - 1.25) * Transform3D(Basis(Vector3.RIGHT, 0.8), Vector3.ZERO), Kit.STRUCTURE)
		_b(x, 0, z, 0.6, 0.7, 0.9, kit.steel)
		_solid(x, z - 0.4, 1.4, 2.8, 1.3)
		kit.put(M.torus(0.3, 0.42), kit.glow(accent, 2.6), _at(x, 2.5, z - 1.5), Kit.GLOW)
		for c in 4:
			kit.cable(Vector3(x + (c - 1.5) * 0.12, 2.5, z - 1.5), Vector3(x + (c - 1.5) * 0.7, size.y - 0.1, z - 2.4), 0.25, 0.03)
		kit.box(Vector3(1.3, 0.8, 0.05), kit.dark, _at(x - 0.95, 2.1, z + 0.4, 0.7), Kit.STRUCTURE)
		kit.box(Vector3(1.2, 0.7, 0.02), kit.glow(accent, 0.7), _at(x - 0.93, 2.1, z + 0.43, 0.7), Kit.GLOW)
	_station(1.0, 0.6, "Jack in")
	_wire_table(5.35, 2.5, _city, "K")
	_person("crowd_c", -3.4, 1.8, 1.2, Color("1c4a30"))
	_screen_desk(-5.4, 3.4, PI / 2, accent)
	_lamp(0.6, 3.6, -1.0, accent, 1.6, 9.0)
	_lamp(-4.0, 3.4, 2.0, Color("60b0ff"), 0.9, 7.0)
	_lamp(4.4, 3.8, 3.4, Color("ff9a50"), 0.8, 6.0)
	_duct(3.0)
	kit.graffiti(_wall(3).translated_local(Vector3(3.2, 1.2, 0)))
	_sign(3, -2.6, 3.6, "NO TRACE", 0.55, accent)
	for k in 7:
		kit.cable(Vector3(-6.0 + k * 1.6, 0.04, -5.0), Vector3(-3.4 + k * 1.2, 0.04, -2.6), 0.0, 0.035)

## A table with the Chromewire over it in light, as the streets above it lie. Fat cables go down through the floor.
## d is the district. It stays dark until `awake`. One stands before it on the side that `yaw` points away from.
func _wire_table(x: float, z: float, city, d: String, yaw := PI / 2) -> void:
	var on := awake or d == "K"
	var hue := Color("35f2e0") if d == "K" else Color(WireMap.DISTRICTS[d].c).lightened(0.2)
	var f := _at(x, 0, z, yaw)
	_station(x - sin(yaw) * 1.95, z - cos(yaw) * 1.95, "Look into the Chromewire", ["Break into the Chromewire"])
	stations[-1].face = yaw
	kit.box(Vector3(3.2, 0.16, 1.9), kit.dark, f.translated_local(Vector3(0, 1.02, 0)), Kit.STRUCTURE)
	kit.box(Vector3(2.3, 0.94, 1.1), kit.steel, f.translated_local(Vector3(0, 0.47, 0)), Kit.STRUCTURE)
	var edge := kit.glow(hue, 2.2 if on else 0.12)
	for s in [-1.0, 1.0]:
		kit.box(Vector3(3.2, 0.03, 0.03), edge, f.translated_local(Vector3(0, 1.1, s * 0.95)), Kit.GLOW)
		kit.box(Vector3(0.03, 0.03, 1.9), edge, f.translated_local(Vector3(s * 1.6, 1.1, 0)), Kit.GLOW)
	for k in 6: # they leave the table at both ends
		var s := -1.0 if k < 3 else 1.0
		var side := (k % 3 - 1) * 0.35
		kit.cable(f * Vector3(s * 1.1, 0.7, side), f * Vector3(s * 1.75, 0.02, side * 1.4), 0.12, 0.05)
	_solid_at(f, 3.2, 1.9, 1.2)
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/wire.gdshader")
	for e in [["color", hue], ["width", 0.22], ["power", 1.3 if on else 0.07]]:
		skin.set_shader_parameter(e[0], e[1])
	var small := M.add(self, WireMap.mesh(WireMap.boxes(city, d)), skin, Vector3.ZERO, false)
	# as large as fits, with the long side along the table
	var area: Vector2 = WireMap.DISTRICTS[d].area.size
	var turned := Basis(Vector3.UP, PI / 2) if area.y > area.x else Basis()
	var fit := minf(3.02 / maxf(area.x, area.y), 1.7 / minf(area.x, area.y))
	small.transform = f.translated_local(Vector3(0, 1.12, 0)) * Transform3D(turned.scaled(Vector3.ONE * fit), Vector3.ZERO)
	for id in WireMap.places(d) if on else []: # a pin for every node
		var at: Vector3 = turned * (WireMap.spot(city, d, id) - WireMap.middle(d)) * fit
		var c := Color(WireMap.DISTRICTS[d].nodes[id].c) if WireMap.DISTRICTS[d].nodes.has(id) else Color("40e8ff")
		kit.bar(f * (at + Vector3(0, 1.1, 0)), f * (at + Vector3(0, 1.85, 0)), 0.008, kit.glow(c, 2.0), Kit.GLOW, 6)
		kit.put(M.sphere(0.045), kit.glow(c, 3.0), f.translated_local(at + Vector3(0, 1.88, 0)), Kit.GLOW)
	if on:
		_lamp(x, 2.6, z, hue, 1.1, 5.0)

func _courier() -> void:
	_counter(2.0, -1.0, 7.0, kit.steel, _paint("a05420"))
	_till(4.4, -1.0)
	_person("crowd_e", 2.0, -2.5, 0.0, Color("c06a20"))
	_station(1.6, 0.5, "Pick up a parcel")
	for k in 3:
		_shelf(-5.4 + k * 5.2, -5.8, 0, 4.6, 4.2, 2)
	# belt that carries parcels in from the wall
	_b(-5.6, 0.9, -1.6, 1.5, 0.2, 6.0, kit.plastic)
	for s in [-1.0, 1.0]:
		_b(-5.6 + s * 0.8, 0.85, -1.6, 0.12, 0.4, 6.0, kit.yellow)
		for k in 3:
			_b(-5.6 + s * 0.7, 0, -4.2 + k * 2.6, 0.12, 0.9, 0.12, kit.steel)
	for k in 4:
		kit.box(Vector3(0.9, 0.6, 0.7), kit.card, _at(-5.6, 1.4, -4.0 + k * 1.5, _rng.randf_range(-0.3, 0.3)), Kit.STRUCTURE)
	_solid(-5.6, -1.6, 1.8, 6.0, 1.8)
	_b(-8.3, 0, 3.2, 0.3, 3.4, 4.0, kit.rusty)
	for k in 3: # courier bikes on the wall side
		var z := 1.9 + k * 1.4
		for s in [-0.62, 0.62]:
			kit.put(M.torus(0.3, 0.46), kit.plastic, _at(-6.9 + s, 0.46, z) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Kit.STRUCTURE)
		kit.put(M.rounded_box(1.1, 0.4, 0.34, 0.14, 0.1), [kit.tarp, kit.green, kit.steel][k], _at(-6.9, 0.62, z), Kit.STRUCTURE)
		kit.box(Vector3(0.05, 0.06, 0.3), kit.glow(Color("ff3030"), 3), _at(-7.48, 0.85, z), Kit.GLOW)
	_solid(-6.9, 3.3, 2.4, 3.8, 1.2)
	_wire_table(6.9, 3.5, _city, "Q")
	kit.boxes(6.6, -3.6, 4)
	_tube(-3.0, 0.6, 3.0, Color("ffe2b8"))
	_tube(4.0, 0.6, 3.0, Color("ffe2b8"))
	_sign(3, -0.4, 4.2, "ON TIME OR ELSE", 0.42, accent)
	kit.screen(_wall(3).translated_local(Vector3(-4.0, 3.4, -0.1)), 3.0, 1.8, 1)

func _gym() -> void:
	_wire_table(7.2, 2.2, _city, "S")
	_rug(3.6, -3.4, 7.6, 5.6, "26262a")
	for k in 2: # racks with loaded bars
		var x := 1.8 + k * 3.8
		for s in [-1.0, 1.0]:
			kit.bar(Vector3(x + s * 1.0, 0, -5.0), Vector3(x + s * 1.0, 3.6, -5.0), 0.08, kit.rusty, Kit.STRUCTURE, 8)
			kit.bar(Vector3(x + s * 1.0, 0.05, -5.8), Vector3(x + s * 1.0, 0.05, -4.0), 0.08, kit.rusty, Kit.STRUCTURE, 8)
		kit.bar(Vector3(x - 1.0, 3.6, -5.0), Vector3(x + 1.0, 3.6, -5.0), 0.08, kit.rusty, Kit.STRUCTURE, 8)
		kit.bar(Vector3(x - 1.75, 2.2, -4.85), Vector3(x + 1.75, 2.2, -4.85), 0.04, kit.steel, Kit.STRUCTURE, 8)
		for s in [-1.0, 1.0]:
			for p in 3:
				kit.put(M.cylinder(0.56 - p * 0.08, 0.56 - p * 0.08, 0.11, 22), [kit.plastic, kit.tarp, kit.dark][p], _at(x + s * (1.28 + p * 0.14), 2.2, -4.85) * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), Kit.STRUCTURE)
		_solid(x, -5.0, 3.6, 1.8, 3.6)
	_station(3.7, -2.6, "Load the bar", ["Power lift"])
	_person("crowd_a", 7.6, -2.6, -1.2, Color("7a2a2a"))
	for k in 3: # heavy bags
		var x := -3.6 - k * 1.9
		kit.bar(Vector3(x, 3.2, -4.6), Vector3(x, size.y, -4.6), 0.03, kit.steel)
		kit.put(M.capsule(0.42, 2.2), [kit.tarp, kit.plastic, kit.rusty][k], _at(x, 2.2, -4.6), Kit.STRUCTURE)
		_solid(x, -4.6, 0.8, 0.8, 3.2)
	_person("crowd_b", -4.4, -3.0, PI, _coat())
	for k in 4: # benches and dumbbell rows
		kit.box(Vector3(0.9, 0.12, 0.3), kit.steel, _at(-6.6 + k * 1.1, 0.9, 6.9), Kit.STRUCTURE)
		for s in [-1.0, 1.0]:
			kit.put(M.cylinder(0.2, 0.2, 0.22, 10), kit.plastic, _at(-6.6 + k * 1.1 + s * 0.28, 1.15, 6.9) * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), Kit.STRUCTURE)
	_b(-5.0, 0, 6.95, 4.6, 0.85, 0.6, kit.dark)
	_solid(-5.0, 6.95, 4.6, 0.8, 1.4)
	_bench(4.6, 6.6, PI, 3.0, kit.dark)
	# three showers in a row, behind a tiled half wall
	var white := _tiles("9ab4b4", "88a4a6", "56605e", Vector2(0.42, 0.21))
	var grey := _tiles("4a5456", "586264", "2c3232", Vector2(0.16, 0.16), 0.0)
	kit.box(Vector3(4.4, 2.2, 0.25), white, _at(-7.2, 1.1, 0.2), Kit.STRUCTURE)
	_b(-7.2, 2.2, 0.2, 4.5, 0.06, 0.32, kit.steel)
	_solid(-7.2, 0.2, 4.4, 0.35, 2.3)
	var row := _at(-9.44, 0, 2.75, PI / 2)
	var wet := _walk_in(row, 4.7, 2.0, 3.9, white, grey, "l", 0.014)
	for k in 3:
		_fittings(row.translated_local(Vector3((k - 1) * 1.45, 0, 0.08)), 3.55, 0.62, 0.17, false)
	for k in 2: # screens between them, short enough to walk round
		_pane(row.translated_local(Vector3((k - 0.5) * 1.45, 0, 0.62)) * Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO), 1.0, 2.1, 0.6)
	_towels(_at(-6.4, 1.75, 0.33), 1.5, ["8a3a34", "c8c0b0", "8a3a34"])
	_lamp(-7.6, 4.3, 2.7, Color("dcf0ff"), 0.9, 6.0)
	_station(-6.6, 2.4, "Take a shower", ["Shower"])
	stations[-1].stage = _shower(Vector3(-8.72, 0.014, 2.75), Vector3(-8.74, 3.55, 2.75), Vector3(-4.9, 2.4, 3.3), 0.17, wet)
	_tube(-4.5, -1.0, 3.2, Color("ffe8c8"))
	_tube(4.0, -1.5, 3.2, Color("ffe8c8"))
	_tube(0, 4.2, 3.0, Color("ffe8c8"), 1.2)
	_sign(0, 4.0, 4.9, "NO EXCUSES", 0.6, accent)
	kit.graffiti(_wall(3).translated_local(Vector3(2.0, 1.4, 0)))
	_duct(0)

## A whole floor at the top: the living room in the middle, bed and bath to the left, kitchen, garden and games to the right.
func _loft(owned: bool) -> void:
	var wood := _paint("5a4330", 0.45)
	var dark_wood := _paint("3a2a1f", 0.5)
	var stone := _paint("c8c4bc", 0.12)
	var fabric := _paint("6a5a48", 0.9)
	# glass from wall to wall at the back, and round both corners
	_glazing(0, 8)
	_glazing(1, 3)
	_glazing(3, 3)
	view = preload("res://scripts/skyline.gd").new()
	add_child(view)
	view.build(kit.font)
	_beams(dark_wood)
	_loft_bedroom(owned, wood)
	_loft_bath(stone, wood)
	_loft_living(wood, stone, fabric)
	_loft_kitchen(wood, dark_wood, stone, fabric)
	_loft_garden(stone, wood)
	_loft_games(wood, dark_wood, fabric)
	_loft_places()
	# the hall by the door
	_rug(0, 9.95, 3.4, 6.5, "3c3430")
	for s in [-1.0, 1.0]:
		_b(s * 3.4, 0, 13.9, 2.2, 1.1, 0.8, dark_wood)
		_solid(s * 3.4, 13.9, 2.2, 0.8, 1.1)
		kit.put(M.cylinder(0.2, 0.14, 0.5, 16), stone, _at(s * 3.4, 1.35, 13.9), Kit.STRUCTURE)
		_leaves(Vector3(s * 3.4, 1.5, 13.9), 1.1, 9, _paint("4a7a4a", 0.7))
		_picture(_wall(2).translated_local(Vector3(-s * 3.4, 3.3, 0.06)), 2.2, 2.0, int(s + 1))
	if owned:
		_wardrobe(-13.0, 14.2, PI, 6.4)
		_station(-9.6, -10.4, "Go to bed", ["Sleep"])
		stations[-1].stage = _sleeper(_at(-12.4, 0, -10.65), 0.9, 3.4, "39465e", [Vector3(3.9, 2.9, 3.4), Vector3(0.3, 1.1, -0.2)], 0.8)
		_station(-13.4, 4.4, "Take a rain shower", ["Rain shower"])
		stations[-1].stage = _shower(Vector3(-16.54, 0.1, 3.5), Vector3(-16.56, 3.9, 3.5), Vector3(-12.3, 2.5, 1.9), 0.42, _wet)
		_station(8.4, 6.3, "Order dinner", ["Order dinner"])
		stations[-1].stage = {"kind": "solo", "look": SPOT + Vector3(8.4, 0, -3.5)}
		_loft_uses()
		_station(0.6, -13.0, "Watch the skyline", ["Watch"])
		stations[-1].stage = {"kind": "solo", "look": SPOT + Vector3(0.6, 0, -26.0)}
	else:
		_person("crowd_c", 1.6, 5.2, 0.2, Color("303844"))
		_station(-0.4, 5.6, "Talk to the agent", ["Buy the loft"])
		kit.box(Vector3(2.4, 1.4, 0.08), kit.dark, _at(-3.0, 2.0, 3.4), Kit.STRUCTURE)
		kit.text("FOR SALE\n25,000", 0.42, kit.glow(accent, 1.8), _at(-3.0, 2.0, 3.47))
		for s in [-1.0, 1.0]:
			kit.bar(Vector3(-3.0 + s, 0, 3.4), Vector3(-3.0 + s, 2.6, 3.4), 0.04, kit.steel)

## Where the scenes in homelife.gd happen.
func _loft_places() -> void:
	_booth(0.2, -3.0, PI, 3.2)
	(get_child(-1) as OmniLight3D).light_energy = 0.5 # the lamps over the sofas do most of it
	booth.floor = [_at(-0.75, 0, -9.0, PI / 2), _at(1.15, 0, -9.0, -PI / 2)].map(func(f): return Transform3D(f.basis, f.origin + SPOT))
	var nook := _at(17.2, 0, 12.0, -PI / 2).translated_local(Vector3(0, 0.07, 0.92))
	places.merge({
		"sofa": {"at": booth.seats[1], "cam": booth.cam},
		"nook": {"at": Transform3D(nook.basis, nook.origin + SPOT), "cam": [SPOT + Vector3(14.6, 2.6, 13.6), SPOT + Vector3(16.6, 1.5, 12.0)]},
		"tub": {"at": Transform3D(Basis(Vector3.UP, -PI / 2), SPOT + Vector3(-12.1, -0.2, -1.9)), "water": SPOT + Vector3(-12.4, 1.05, -1.9),
			"cam": [SPOT + Vector3(-14.6, 2.7, 0.3), SPOT + Vector3(-12.1, 1.55, -1.8)]},
		"hob": SPOT + Vector3(17.25, 1.68, 6.1), "glass": SPOT + Vector3(0.4, 0, -13.6), "party": SPOT + Vector3(0.6, 0, -10.6),
		"scope": {"stand": SPOT + Vector3(-4.42, 0, -11.65), "eye": SPOT + Vector3(-4.31, 2.1, -12.52), "way": Vector3(0.3, 0.24, -1.5).normalized()},
		"pond": {"feed": SPOT + Vector3(14.6, 0.47, -8.6)}})

func _loft_uses() -> void:
	var alone := func(look: Vector3) -> void: stations[-1].stage = {"kind": "solo", "look": SPOT + look}
	_station(0.2, -4.5, "Sit by the fire", ["Put your feet up", "Invite", "Throw"])
	alone.call(Vector3(0.2, 0, -9.0))
	_station(-3.0, 12.3, "Call someone over", ["Invite", "Throw"])
	alone.call(Vector3(-3.4, 0, 13.9))
	_station(15.9, 6.4, "Use the kitchen", ["Cook", "Make a coffee"])
	alone.call(Vector3(17.4, 0, 6.4))
	_station(-12.2, 0.2, "Take a bath", ["Take a hot bath"])
	alone.call(Vector3(-12.4, 0, -1.9))
	_station(-4.4, -11.6, "Use the telescope", ["Look through"])
	alone.call(Vector3(-4.0, 0, -14.0))
	_station(9.2, 11.0, "Play pool", ["Play some pool"])
	alone.call(Vector3(12.2, 0, 11.0))
	_station(14.4, -6.95, "Feed the koi", ["Feed"])
	alone.call(Vector3(14.6, 0, -9.0))
	_station(5.6, 12.6, "Play a record", ["Put on"])
	alone.call(Vector3(5.6, 0, 14.0))
	_station(15.8, 13.4, "Read a book", ["Read"])
	alone.call(Vector3(17.2, 0, 12.0))

## Wooden beams across the ceiling with a warm line of light along each, and the pillars that carry them.
func _beams(wood: Dictionary) -> void:
	for x in [-6.6, 6.6]:
		_b(x, size.y - 0.75, 0, 0.6, 0.7, size.z, wood)
		kit.box(Vector3(0.12, 0.05, size.z - 1.0), kit.glow(Color("ffc890"), 2.0), _at(x, size.y - 0.78, 0), Kit.GLOW)
	for z in [-9.0, -1.5, 6.0]:
		_b(0, size.y - 0.5, z, size.x, 0.45, 0.4, wood)
	for x in [-6.6, 6.6]:
		_b(x, 0, 6.0, 0.7, size.y - 0.7, 0.7, _paint("6e675e", 0.8))
		_solid(x, 6.0, 0.7, 0.7, size.y)
	kit.box(Vector3(34.4, 0.06, 0.08), kit.glow(Color("ffc890"), 1.6), _at(0, size.y - 0.3, -size.z * 0.5 + 0.3), Kit.GLOW)
	_lamp(0, 6.4, 1.0, Color("ffd8a8"), 1.7, 16.0)

## An open wall of wooden slats.
func _slats(x: float, z: float, yaw: float, w: float, h: float, wood: Dictionary) -> void:
	var f := _at(x, 0, z, yaw)
	for k in int(w / 0.34):
		kit.box(Vector3(0.1, h, 0.26), wood, f.translated_local(Vector3((k + 0.5) * 0.34 - w * 0.5, h * 0.5, 0)), Kit.STRUCTURE)
	for y in [0.06, h - 0.06]:
		kit.box(Vector3(w, 0.12, 0.3), kit.dark, f.translated_local(Vector3(0, y, 0)), Kit.STRUCTURE)
	_solid_at(f, w, 0.35, h)

## A framed picture: bands of colour that glow a little.
func _picture(f: Transform3D, w: float, h: float, which: int) -> void:
	kit.box(Vector3(w + 0.16, h + 0.16, 0.06), kit.dark, f, Kit.STRUCTURE)
	var hues: Array = [["2a3a6a", "d8603a", "f0b860", "f4e0b8"], ["3a1a4a", "b03a7a", "f08a5a", "35c8d0"], ["143a3a", "2a7a6a", "8ac0a0", "f0e0a0"]][which % 3]
	kit.box(Vector3(w, h, 0.02), kit.glow(Color(hues[0]), 0.35), f.translated_local(Vector3(0, 0, 0.04)), Kit.GLOW)
	kit.put(M.cylinder(h * 0.27, h * 0.27, 0.01, 32), kit.glow(Color(hues[1]), 0.7), f.translated_local(Vector3(w * 0.12, h * 0.1, 0.055)) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Kit.GLOW)
	for k in 5:
		kit.box(Vector3(w, h * (0.035 + 0.02 * k), 0.012), kit.glow(Color(hues[2 + k % 2]), 0.45), f.translated_local(Vector3(0, -h * (0.06 + 0.085 * k), 0.06)), Kit.GLOW)

func _loft_bedroom(owned: bool, wood: Dictionary) -> void:
	# the head of the bed is towards the glass, slats keep the living room out
	_rug(-12.4, -9.8, 7.6, 6.6, "4a4654")
	_bed_on(_at(-12.4, 0, -10.65), 3.4, 0.9, [-0.8, 0.8], "b8b2a8")
	_solid(-12.4, -10.65, 3.55, MATTRESS + 0.2, 1.0)
	if not owned: # whoever owns it has a quilt, see _sleeper
		kit.put(M.cushion(3.5, 0.36, 2.75, 0.2), _paint("39465e", 0.9), _at(-12.4, 0.62, -10.12), Kit.STRUCTURE)
	kit.put(M.rounded_box(5.6, 1.7, 0.22, 0.1, 0.08), _paint("4a4048", 0.9), _at(-12.4, 0.85, -12.75), Kit.STRUCTURE)
	_solid(-12.4, -12.75, 5.6, 0.3, 1.7)
	for s in [-1.0, 1.0]:
		var x: float = -12.4 + s * 2.35
		_b(x, 0, -12.15, 0.9, 0.85, 0.8, wood)
		_solid(x, -12.15, 0.9, 0.8, 0.85)
		kit.put(M.sphere(0.22), kit.glow(Color("ffc080"), 2.4), _at(x, 1.12, -12.15), Kit.GLOW)
	_lamp(-15.0, 2.2, -11.6, Color("ffb878"), 1.1, 7.0)
	_lamp(-9.8, 2.2, -11.6, Color("ffb878"), 0.9, 6.0)
	_slats(-6.6, -8.6, PI / 2, 6.0, 4.4, wood)
	# a chaise by the corner window and a low chest at the foot
	_bench(-16.4, -6.6, PI / 2, 2.6, _paint("5a6a78", 0.9))
	_plant(-17.0, -13.8, 2.6)
	_plant(-7.6, -13.9, 2.2)

func _loft_bath(stone: Dictionary, wood: Dictionary) -> void:
	# a stone wall between bath and bedroom
	_b(-14.0, 0, -3.4, 8.0, 4.4, 0.4, _paint("5c5a58", 0.7))
	_solid(-14.0, -3.4, 8.0, 0.4, 4.4)
	_b(-14.0, 0.0, 1.1, 8.0, 0.012, 8.6, _paint("8a8e90", 0.3))
	# the tub, with the water in it
	kit.put(M.rounded_box(3.4, 1.05, 1.7, 0.7, 0.12), stone, _at(-12.4, 0.0, -1.9), Kit.STRUCTURE)
	kit.put(M.rounded_box(2.9, 0.03, 1.25, 0.55, 0.01), kit.glow(Color("5ab8d0"), 0.35), _at(-12.4, 1.04, -1.9), Kit.GLOW)
	kit.bar(Vector3(-14.3, 0, -1.9), Vector3(-14.3, 1.7, -1.9), 0.05, kit.steel)
	kit.bar(Vector3(-14.3, 1.7, -1.9), Vector3(-13.7, 1.6, -1.9), 0.04, kit.steel)
	_solid(-12.4, -1.9, 3.4, 1.7, 1.1)
	# basins under a long mirror
	_b(-17.45, 0.75, -0.6, 1.0, 0.75, 3.6, wood)
	_b(-17.4, 1.5, -0.6, 1.15, 0.1, 3.8, stone)
	_solid(-17.45, -0.6, 1.1, 3.8, 1.6)
	for z in [-1.5, 0.3]:
		kit.put(M.cylinder(0.36, 0.26, 0.2, 24), _paint("e8e6e0", 0.1), _at(-17.35, 1.7, z), Kit.STRUCTURE)
	kit.box(Vector3(0.05, 1.7, 3.4), kit.worn(Color("8f9ea8"), 0.08, 0.95, 0.0), _at(-17.9, 2.9, -0.6), Kit.STRUCTURE)
	kit.box(Vector3(0.05, 0.06, 3.5), kit.glow(Color("fff0d8"), 2.6), _at(-17.86, 3.8, -0.6), Kit.GLOW)
	# a walk-in shower in marble and glass
	var stall := _at(-17.94, 0, 3.5, PI / 2)
	var marble := _tiles("d8d4cc", "bab6b0", "a8a49c", Vector2(1.06, 0.72), 0.0, 1.0)
	var slate := _tiles("4c5054", "5a5e62", "34383a", Vector2(0.22, 0.22), 0.0)
	_wet = _walk_in(stall, 3.3, 2.7, 4.5, marble, slate, "rlf", 0.1) # a step up, well clear of the stone floor
	_solid(-16.6, 3.5, 2.7, 3.3, 0.3) # nobody wades through the step
	_fittings(stall.translated_local(Vector3(0, 0, 0.08)), 3.9, 1.3, 0.42)
	_niche(stall, 1.0, 2.1, 0.8, Color("ffe0b0"))
	kit.box(Vector3(3.1, 0.05, 0.05), kit.glow(Color("fff0d8"), 2.0), stall.translated_local(Vector3(0, 4.58, 0.14)), Kit.GLOW)
	kit.put(M.rounded_box(0.5, 0.9, 0.5, 0.08, 0.04), wood, _at(-17.5, 0.1, 4.75), Kit.STRUCTURE)
	_towels(_wall(1).translated_local(Vector3(-6.0, 1.95, 0.02)), 1.5, ["e8e0d0", "c08a6a", "e8e0d0"])
	kit.put(M.rounded_box(1.7, 0.05, 1.0, 0.1, 0.02), _paint("d8d0c0", 1.0), _at(-14.4, 0.0, 2.8), Kit.STRUCTURE)
	_lamp(-16.2, 5.0, 3.4, Color("eaf6ff"), 1.0, 6.0)
	_lamp(-15.0, 4.2, -0.6, Color("fff0dc"), 0.9, 7.0)
	# a second wall of slats towards the dressing corner
	_slats(-13.6, 7.4, 0.0, 6.0, 3.6, wood)
	_rug(-13.0, 11.2, 6.4, 3.6, "4a3844")
	kit.put(M.rounded_box(2.2, 0.6, 1.0, 0.25, 0.1), _paint("7a4a5a", 0.9), _at(-9.4, 0.0, 9.6), Kit.STRUCTURE)
	_solid(-9.4, 9.6, 2.2, 1.0, 0.7)
	_picture(_wall(1).translated_local(Vector3(-11.0, 2.8, 0.06)), 2.6, 3.0, 1)
	_lamp(-12.6, 4.6, 10.6, Color("ffd8b0"), 0.9, 7.0)

func _loft_living(wood: Dictionary, stone: Dictionary, fabric: Dictionary) -> void:
	_rug(0.2, -6.2, 9.6, 7.0, "4a4038")
	_bench(0.2, -3.0, PI, 6.6, fabric)
	_bench(-3.9, -6.2, PI / 2, 3.4, fabric)
	_bench(4.3, -6.2, -PI / 2, 3.4, fabric)
	for k in 4: # cushions
		kit.put(M.rounded_box(0.62, 0.62, 0.2, 0.12, 0.08), _paint(["c8703a", "3a6a78", "d8b060", "7a4a6a"][k], 0.95), _at(-2.2 + k * 1.6, 0.85, -3.05) * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3.ZERO), Kit.STRUCTURE)
	kit.put(M.rounded_box(3.4, 0.5, 1.5, 0.3, 0.06), kit.glass, _at(0.2, 0.0, -6.2), Kit.STRUCTURE)
	kit.put(M.rounded_box(3.0, 0.02, 1.1, 0.25, 0.01), kit.glow(Color("ff9a50"), 0.5), _at(0.2, 0.5, -6.2), Kit.GLOW)
	_solid(0.2, -6.2, 3.4, 1.5, 0.6)
	for e in [[-0.6, -6.0], [1.0, -6.5]]:
		kit.put(M.cylinder(0.16, 0.12, 0.24, 14), stone, _at(e[0], 0.64, e[1]))
	_lamp(0.2, 2.4, -6.0, Color("ffb070"), 1.3, 8.0)
	# a fire in a stone trough behind the sofa, open to the hall as well
	_b(0.2, 0, -1.2, 5.0, 0.75, 0.9, _paint("4c4a48", 0.75))
	_solid(0.2, -1.2, 5.0, 0.9, 1.2)
	for k in 44: # thin tongues of every height, red outside and yellow within
		var inner := k % 3 == 0
		var high := (0.16 if inner else 0.22) + 0.34 * absf(sin(k * 2.3) * sin(k * 0.7 + 0.5))
		kit.put(M.capsule(0.035 if inner else 0.05, high + 0.1), kit.glow(Color("ffc060") if inner else Color("ff5a18"), 1.8 if inner else 1.0), _at(-2.0 + k * 0.1, 0.72 + high * 0.4, -1.2 + 0.16 * sin(k * 4.0)) * Transform3D(Basis(Vector3.BACK, 0.22 * sin(k * 1.7)), Vector3.ZERO), Kit.GLOW)
	_lamp(0.2, 1.9, -0.4, Color("ff8a40"), 1.1, 6.0)
	# a cluster of lamps over the sofas
	for k in 7:
		var a := TAU * k / 7.0
		var y := 4.6 + 0.35 * sin(k * 2.6)
		var x := 0.2 + cos(a) * 1.1
		var z := -6.2 + sin(a) * 1.1
		kit.bar(Vector3(x, y, z), Vector3(x, size.y, z), 0.012, kit.cable_mat)
		kit.put(M.sphere(0.2), kit.glow(Color("ffc890"), 0.9), _at(x, y, z), Kit.GLOW)
	# a telescope at the glass
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		kit.bar(Vector3(-4.2, 2.1, -13.2), Vector3(-4.2 + cos(a) * 0.6, 0, -13.2 + sin(a) * 0.6), 0.035, wood)
	kit.bar(Vector3(-4.3, 2.12, -12.6), Vector3(-4.0, 2.6, -14.1), 0.1, _paint("b89050", 0.25, 0.9), Kit.STRUCTURE, 14)
	_solid(-4.2, -13.2, 1.1, 1.4, 1.6)

func _loft_kitchen(wood: Dictionary, dark_wood: Dictionary, stone: Dictionary, fabric: Dictionary) -> void:
	# a long island, with the cupboards on the wall behind it
	_counter(12.4, 4.4, 6.4, stone, _paint("40352c", 0.5))
	for k in 4:
		_stool(10.1 + k * 1.5, 5.9, fabric)
	for k in 3:
		_pendant(10.6 + k * 1.8, 4.0, 4.4, Color("ffc890"), 0.7, 5.5)
	kit.put(M.cylinder(0.42, 0.22, 0.2, 24), dark_wood, _at(13.6, 1.76, 4.3), Kit.STRUCTURE)
	for k in 5:
		kit.put(M.sphere(0.12), _paint(["d8602a", "e0a030", "9ab040"][k % 3], 0.4), _at(13.6 + cos(k * 1.3) * 0.18, 1.9 + 0.02 * k, 4.3 + sin(k * 1.3) * 0.18))
	_b(17.45, 0, 4.0, 1.0, 1.55, 7.4, dark_wood)
	_b(17.4, 1.55, 4.0, 1.1, 0.1, 7.5, stone)
	_b(17.6, 2.9, 4.0, 0.75, 1.5, 7.4, dark_wood)
	kit.box(Vector3(0.05, 0.04, 7.0), kit.glow(Color("ffe0b8"), 2.2), _at(17.3, 2.86, 4.0), Kit.GLOW)
	for k in 8:
		kit.box(Vector3(0.03, 1.3, 0.03), kit.steel, _at(16.93, 0.78, 0.8 + k * 0.92))
		kit.box(Vector3(0.03, 1.3, 0.03), kit.steel, _at(17.2, 3.65, 0.8 + k * 0.92))
	kit.box(Vector3(0.04, 0.6, 1.0), kit.glow(Color("ff9a40"), 0.9), _at(16.93, 0.85, 5.4), Kit.GLOW)
	_b(17.4, 0, 8.5, 1.1, 4.4, 1.5, kit.steel)
	# a hob with a pan, a chopping board and a coffee machine
	_b(17.35, 1.65, 6.1, 0.85, 0.02, 1.3, kit.plastic)
	for z in [5.75, 6.1, 6.45]:
		kit.put(M.torus(0.13, 0.15), kit.glow(Color("ff5a20"), 1.2 if z == 6.1 else 0.15), _at(17.25, 1.675, z), Kit.GLOW)
	kit.put(M.cylinder(0.27, 0.22, 0.1, 24), kit.dark, _at(17.25, 1.73, 6.1), Kit.STRUCTURE)
	kit.put(M.cylinder(0.23, 0.23, 0.02, 24), _paint("d88a3a", 0.5), _at(17.25, 1.775, 6.1))
	kit.bar(Vector3(17.05, 1.76, 5.95), Vector3(16.75, 1.82, 5.75), 0.025, kit.dark)
	kit.put(M.rounded_box(0.5, 0.04, 0.8, 0.06, 0.01), wood, _at(17.15, 1.65, 7.3), Kit.STRUCTURE)
	for k in 5:
		kit.put(M.cylinder(0.05, 0.05, 0.03, 10), _paint(["d84030", "4a9a3a"][k % 2], 0.4), _at(17.2 + 0.08 * (k % 2), 1.71, 7.1 + k * 0.08))
	_b(17.4, 1.65, 3.9, 0.6, 0.62, 0.55, kit.dark)
	_b(17.08, 1.75, 3.9, 0.12, 0.04, 0.34, kit.steel)
	kit.box(Vector3(0.02, 0.05, 0.3), kit.glow(Color("ffb060"), 1.6), _at(17.09, 2.18, 3.9), Kit.GLOW)
	_solid(17.45, 4.6, 1.1, 9.2, 4.4)
	_lamp(15.4, 4.4, 4.4, Color("ffe0c0"), 0.9, 7.0)
	# a dinner table for eight
	_rug(11.4, -1.0, 7.4, 4.2, "3a3a40")
	kit.put(M.rounded_box(5.4, 0.12, 1.7, 0.2, 0.05), wood, _at(11.4, 1.24, -1.0), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		_b(11.4 + s * 1.8, 0, -1.0, 0.16, 1.24, 1.2, kit.dark)
		for k in 4:
			_chair(9.45 + k * 1.3, -1.0 + s * 1.35, PI if s > 0.0 else 0.0, fabric)
	_solid(11.4, -1.0, 5.4, 3.6, 1.4)
	for k in 4:
		for s in [-1.0, 1.0]:
			kit.put(M.cylinder(0.27, 0.2, 0.03, 20), stone, _at(9.45 + k * 1.3, 1.38, -1.0 + s * 0.5), Kit.LITTER)
	for k in 3:
		kit.put(M.cylinder(0.035, 0.035, 0.34, 8), _paint("efe2c4", 0.6), _at(10.9 + k * 0.5, 1.53, -1.0))
		kit.put(M.sphere(0.035), kit.glow(Color("ffb050"), 5), _at(10.9 + k * 0.5, 1.75, -1.0), Kit.GLOW)
	_lamp(11.4, 3.4, -1.0, Color("ffc080"), 1.0, 7.0)

## A pool with stepping stones and a small tree, where the two walls of glass meet.
func _loft_garden(stone: Dictionary, wood: Dictionary) -> void:
	var x := 13.0
	var z := -10.4
	kit.put(M.rounded_box(8.0, 0.4, 5.6, 0.5, 0.08), _paint("55565a", 0.7), _at(x, 0.0, z), Kit.STRUCTURE)
	kit.put(M.rounded_box(7.4, 0.03, 5.0, 0.4, 0.01), kit.glow(Color("1a6a78"), 0.4), _at(x, 0.39, z), Kit.GLOW)
	_solid(x, z, 8.0, 5.6, 0.45)
	for e in [[-2.6, 1.5, 0.5], [-1.5, 0.9, 0.6], [-0.4, 1.6, 0.45]]:
		kit.put(M.cylinder(e[2], e[2] * 1.05, 0.12, 14), stone, _at(x + e[0], 0.45, z + e[1]), Kit.STRUCTURE)
	# koi, in the open half of the pool
	for k in 6:
		_fish(["ff7a30", "ffe8d8", "ff5a20", "ffc040", "f0f0f4", "ff7a30"][k], "ffe8d8", Vector3(x - 1.3, 0.425, z + 0.3), Vector2(0.9 + 0.22 * k, 0.7 + 0.2 * k), (0.32 - 0.025 * k) * (1.0 if k % 2 else -1.0), k * 1.9)
	# the island with the tree
	kit.put(M.cylinder(1.35, 1.6, 0.5, 24), _paint("3a4a30", 0.95), _at(x + 2.0, 0.55, z - 0.8), Kit.STRUCTURE)
	var trunk := [Vector3(x + 2.0, 0.7, z - 0.8), Vector3(x + 1.7, 1.9, z - 0.7), Vector3(x + 2.2, 3.0, z - 1.0), Vector3(x + 1.9, 4.0, z - 0.8)]
	for k in 3:
		kit.bar(trunk[k], trunk[k + 1], 0.17 - k * 0.04, _paint("4a3426", 0.9), Kit.STRUCTURE, 10)
	for e in [[1, -1.2, 0.9, 0.5], [2, 1.2, 0.7, -0.3], [2, -0.9, 0.8, -0.8], [3, 0.5, 0.5, 0.7], [3, 0.0, 0.7, 0.0]]:
		var from: Vector3 = trunk[e[0]]
		var tip := from + Vector3(e[1], e[2], e[3])
		kit.bar(from, tip, 0.05, _paint("4a3426", 0.9), Kit.STRUCTURE, 7)
		for k in 3:
			_leaves(tip + Vector3(0.25 * cos(k * 2.1), 0.0, 0.25 * sin(k * 2.1)), 1.0, 16, _paint(["d87a9a", "e8a0b4", "c85a80"][k], 0.8))
	_lamp(x + 0.6, 2.2, z + 0.8, Color("ffb8c8"), 1.0, 7.0)
	_lamp(x - 1.0, 0.9, z, Color("50c8d8"), 0.7, 5.0)
	_plant(17.0, -5.6, 2.8)
	_plant(8.0, -13.9, 2.4)
	_bench(13.0, -5.2, PI, 3.0, wood)

## One that swims in an oval around `middle`, `wide` to the sides, `pace` in radians a second.
func _fish(back: String, fins: String, middle: Vector3, wide: Vector2, pace: float, late: float, tall := 0.025) -> void:
	var fish := Node3D.new()
	add_child(fish)
	var body := M.add(fish, M.sphere(1.0), M.neon(Color(back), 0.7), Vector3.ZERO, false)
	body.scale = Vector3(0.09, tall, 0.28)
	var tail := Node3D.new()
	tail.position.z = -0.24
	fish.add_child(tail)
	M.add(tail, M.sphere(1.0), M.neon(Color(fins), 0.7), Vector3(0, 0.002, -0.1), false).scale = Vector3(0.085, 0.012, 0.11) if tall < 0.05 else Vector3(0.012, 0.085, 0.11)
	_koi.append({"node": fish, "middle": middle, "wide": wide, "pace": pace, "late": late, "food": Vector3.ZERO})

func _loft_games(wood: Dictionary, dark_wood: Dictionary, fabric: Dictionary) -> void:
	# a pool table under its own lamp
	_rug(12.2, 11.0, 7.4, 5.0, "2c3a44")
	kit.put(M.rounded_box(4.6, 0.36, 2.5, 0.18, 0.06), dark_wood, _at(12.2, 1.0, 11.0), Kit.STRUCTURE)
	_b(12.2, 1.35, 11.0, 4.1, 0.025, 2.0, _paint("1f6a5a", 0.95))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_b(12.2 + sx * 1.95, 0, 11.0 + sz * 0.95, 0.24, 1.0, 0.24, dark_wood)
		for k in 3:
			kit.put(M.cylinder(0.11, 0.11, 0.03, 14), kit.plastic, _at(12.2 + (k - 1) * 2.02, 1.37, 11.0 + sx * 0.98))
	for sz in [-1.0, 1.0]: # cushions, open at the pockets
		for sx in [-1.0, 1.0]:
			_b(12.2 + sx * 1.01, 1.36, 11.0 + sz * 1.1, 1.74, 0.1, 0.2, dark_wood)
	for sx in [-1.0, 1.0]:
		_b(12.2 + sx * 2.14, 1.36, 11.0, 0.2, 0.1, 1.7, dark_wood)
	var table := Pool.new()
	add_child(table)
	table.position = Vector3(12.2, 1.44, 11.0)
	places.pool = table
	_solid(12.2, 11.0, 4.7, 2.6, 1.4)
	_b(12.2, 3.6, 11.0, 2.8, 0.22, 0.6, kit.dark)
	kit.box(Vector3(2.6, 0.04, 0.4), kit.glow(Color("ffe0b0"), 2.8), _at(12.2, 3.58, 11.0), Kit.GLOW)
	for s in [-1.0, 1.0]:
		kit.bar(Vector3(12.2 + s, 3.8, 11.0), Vector3(12.2 + s, size.y, 11.0), 0.015, kit.cable_mat)
	_lamp(12.2, 3.3, 11.0, Color("ffe0b8"), 1.1, 6.0)
	# a record player on a low cabinet
	_b(5.6, 0, 14.35, 1.7, 1.2, 0.8, dark_wood)
	_solid(5.6, 14.35, 1.7, 0.8, 1.2)
	kit.put(M.rounded_box(0.8, 0.12, 0.62, 0.05, 0.02), wood, _at(5.5, 1.2, 14.3), Kit.STRUCTURE)
	_platter = Node3D.new()
	add_child(_platter)
	_platter.position = Vector3(5.42, 1.34, 14.3)
	M.add(_platter, M.cylinder(0.25, 0.25, 0.02, 32), M.pbr(Color("141216"), 0.2, 0.1), Vector3.ZERO)
	M.add(_platter, M.cylinder(0.08, 0.08, 0.024, 24), M.pbr(Color("ff3d8b"), 0.5, 0.0), Vector3.ZERO)
	M.add(_platter, M.rounded_box(0.05, 0.026, 0.012, 0.004), M.pbr(Color("f4ecdc"), 0.5, 0.0), Vector3(0.05, 0.0, 0))
	kit.bar(Vector3(5.8, 1.42, 14.1), Vector3(5.56, 1.37, 14.35), 0.012, kit.steel)
	# books and records along the front wall
	_shelf(9.0, 14.4, PI, 4.0, 4.2, 3)
	_picture(_wall(2).translated_local(Vector3(-14.2, 3.0, 0.06)), 3.6, 2.2, 2)
	_bench(17.2, 12.0, -PI / 2, 2.6, fabric)

# ---------- everyone else's buildings ----------
func _store() -> void:
	for k in 2:
		_shelf(-3.4 + k * 3.4, -1.6, PI / 2, 5.0, 2.6, [0, 1][k], true)
	_shelf(-1.0, -5.5, 0, 9.0, 3.4, 0)
	for k in 3: # coolers
		var z := -3.6 + k * 2.0
		_b(-6.5, 0, z, 0.9, 3.4, 1.9, kit.steel)
		kit.box(Vector3(0.03, 2.7, 1.6), kit.glow(Color("a8e8ff"), 0.6), _at(-6.03, 1.8, z), Kit.GLOW)
		for r in 4:
			for c in 5:
				kit.put(M.cylinder(0.06, 0.09, 0.4, 8), kit.worn(Color.from_hsv(_rng.randf(), 0.6, 0.6), 0.3, 0.2, 0.0), _at(-5.95, 0.85 + r * 0.62, z - 0.6 + c * 0.3), Kit.LITTER)
	_solid(-6.5, -1.6, 1.0, 6.0, 3.4)
	_counter(4.6, 1.2, 3.6, _paint("8a8a80", 0.3), _paint("3c5a50"), -PI / 2)
	_till(4.6, 1.8)
	_person(_anyone(), 5.9, 1.2, -PI / 2, _coat())
	_station(3.2, 1.2, "Buy something")
	_tube(-2.4, 0.6, 3.0, Color("e8fff4"))
	_tube(2.8, 0.6, 3.0, Color("e8fff4"))
	kit.camera_(_wall(0).translated_local(Vector3(6.2, 0, 0)), 4.2)
	kit.posters(_wall(2).translated_local(Vector3(4.0, 0.4, 0)))
	_sign(3, 2.6, 3.6, "SNACKS", 0.6, accent)

func _pawn() -> void:
	_counter(0, -2.0, 8.6, kit.glass, _paint("4a3422"))
	for k in 9: # bars over the counter
		kit.bar(Vector3(-4.2 + k * 1.05, 1.65, -2.3), Vector3(-4.2 + k * 1.05, size.y, -2.3), 0.035, kit.rusty, Kit.STRUCTURE)
	_person(_anyone(), 0.6, -3.5, 0.0, _coat())
	_shelf(-3.0, -5.0, 0, 5.0, 3.4, 3)
	_shelf(3.0, -5.0, 0, 5.0, 3.4, 3)
	_shelf(-5.5, 1.6, PI / 2, 4.6, 3.0, 3)
	for k in 5: # somebody's guitars and somebody's arms
		var x := 1.4 + k * 0.8
		var f := _wall(3).translated_local(Vector3(-x + 2.4, 3.0, 0.15))
		if k % 2 == 0:
			kit.put(M.cylinder(0.34, 0.34, 0.12, 18), kit.tarp, f * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, -0.4, 0)), Kit.STRUCTURE)
			kit.box(Vector3(0.1, 1.2, 0.08), kit.dark, f.translated_local(Vector3(0, 0.35, 0)), Kit.STRUCTURE)
		else:
			kit.put(M.capsule(0.13, 0.8), kit.steel, f.translated_local(Vector3(0, 0.3, 0)), Kit.STRUCTURE)
			kit.put(M.capsule(0.1, 0.8), kit.steel, f.translated_local(Vector3(0, -0.4, 0.08)), Kit.STRUCTURE)
	_station(0.6, -0.6, "Look through the junk")
	_crate(4.8, 3.8, 1.1)
	_crate(4.8, 3.8, 0.8, 1.1)
	_pendant(-2.4, 3.6, 0.8, Color("ffb060"), 1.8, 8.0)
	_pendant(2.8, 3.6, 0.8, Color("ffb060"), 1.8, 8.0)
	_lamp(0, 4.0, -3.8, Color("ffd0a0"), 1.0, 6.0)
	_sign(0, 0, 4.2, "NO REFUNDS", 0.5, accent)

func _pharmacy() -> void:
	_counter(0, -2.2, 6.6, _paint("d8dcd8", 0.2), _paint("7c9c96"))
	_till(2.2, -2.2)
	_person("crowd_c", -0.4, -3.6, 0.0, Color("c8d0cc"))
	_shelf(-2.9, -5.0, 0, 5.2, 3.6, 1)
	_shelf(2.9, -5.0, 0, 5.2, 3.6, 0)
	_shelf(-5.5, 1.0, PI / 2, 4.4, 2.8, 0)
	_shelf(5.5, 0.6, -PI / 2, 4.0, 2.8, 1)
	_station(-0.4, -0.8, "Talk to the pharmacist")
	for a in 2: # green cross
		kit.box(Vector3(1.2 if a else 0.36, 0.36 if a else 1.2, 0.08), kit.glow(Color("30ff80"), 2.0), _at(0, 4.0, -5.42), Kit.GLOW)
	_bench(3.6, 4.6, PI, 2.6, kit.green)
	_plant(-4.9, 4.6, 1.6)
	_tube(-2.0, 0.6, 2.6, Color("e8fffa"))
	_tube(2.4, 0.6, 2.6, Color("e8fffa"), 1.6)

func _bar() -> void:
	_counter(-1.0, -2.6, 9.0, _paint("3a2014", 0.18), _paint("4a2a1c"))
	_shelf(-1.0, -5.5, 0, 9.0, 3.4, 1)
	kit.box(Vector3(9.0, 0.06, 0.06), kit.glow(accent, 2.4), _at(-1.0, 3.6, -5.2), Kit.GLOW)
	_lamp(-1.0, 3.4, -4.2, accent, 1.2, 7.0)
	_person(_anyone(), -1.4, -4.1, 0.0, _coat())
	for k in 6:
		_stool(-4.8 + k * 1.5, -1.2, kit.tarp)
	_station(1.4, -1.0, "Order a drink")
	_person(_anyone(), -4.6, 0.4, 2.8, _coat())
	for k in 2:
		_bench(6.6, -3.0 + k * 4.0, -PI / 2, 3.0, kit.tarp)
		_table(5.0, -3.0 + k * 4.0, 0.7)
		_pendant(5.0, 3.2, -3.0 + k * 4.0, Color("ff8a48"), 1.2, 6.0)
	_booth(6.6, 1.0, -PI / 2, 1.6)
	# pool table
	_b(-3.4, 1.15, 2.8, 3.6, 0.25, 2.0, kit.rusty)
	_b(-3.4, 1.4, 2.8, 3.3, 0.03, 1.7, _paint("1c5a44", 0.95))
	for s in [Vector2(-1.5, -0.7), Vector2(1.5, -0.7), Vector2(-1.5, 0.7), Vector2(1.5, 0.7)]:
		_b(-3.4 + s.x, 0, 2.8 + s.y, 0.24, 1.15, 0.24, kit.dark)
	for k in 7:
		kit.put(M.sphere(0.06), kit.worn(Color.from_hsv(k / 7.0, 0.8, 0.7), 0.1, 0.0, 0.0), _at(-3.4 + _rng.randf_range(-1.3, 1.3), 1.49, 2.8 + _rng.randf_range(-0.6, 0.6)), Kit.LITTER)
	_solid(-3.4, 2.8, 3.6, 2.0, 1.5)
	_pendant(-3.4, 3.4, 2.8, Color("ffd090"), 1.4, 6.0)
	_window(1, -1.4, 2.7, 3.0, 1.8, 1.0)
	_sign(3, 3.4, 3.8, "COLD BEER", 0.5, accent)
	kit.graffiti(_wall(2).translated_local(Vector3(-4.4, 0.8, 0)))

## A small stage, a singer and people who came for the song.
func _lounge() -> void:
	kit.put(M.cylinder(3.0, 3.1, 0.4, 40), _paint("2c1016", 0.25), _at(-2.0, 0.2, -4.4), Kit.STRUCTURE)
	kit.put(M.torus(3.0, 3.07), kit.glow(accent, 2.4), _at(-2.0, 0.36, -4.4), Kit.GLOW)
	_solid(-2.0, -4.4, 5.4, 5.0, 0.6)
	var red := _paint("7a1428", 0.85)
	for k in 26: # curtain
		kit.put(M.cylinder(0.2, 0.24, 4.6, 8), red, _at(-6.6 + k * 0.37, 2.3, -6.6 + 0.08 * (k % 2)), Kit.STRUCTURE)
	_person("crowd_a", -2.0, -4.2, 0.0, Color("7a1428"), true)
	kit.bar(Vector3(-2.0, 0.4, -3.4), Vector3(-2.0, 2.2, -3.4), 0.03, kit.steel)
	kit.put(M.sphere(0.1), kit.steel, _at(-2.0, 2.25, -3.4))
	_lamp(-2.0, 4.6, -2.6, Color("ffc8a0"), 2.6, 8.0)
	_counter(5.6, -1.6, 7.0, _paint("2a0e14", 0.12, 0.3), _paint("4a1622"), -PI / 2)
	_shelf(8.0, -1.6, -PI / 2, 6.0, 3.4, 1)
	kit.box(Vector3(0.05, 0.06, 6.0), kit.glow(accent, 2.4), _at(7.6, 3.6, -1.6), Kit.GLOW)
	_lamp(6.6, 3.6, -1.6, accent, 1.6, 8.0)
	_person(_anyone(), 7.0, -1.6, -PI / 2, _coat())
	for k in 4:
		_stool(4.2, -4.0 + k * 1.5, red)
	_station(4.0, 2.6, "Order a cocktail")
	_booth(-7.4, 4.2, PI / 2, 1.7, -1.0)
	for k in 2:
		_bench(-7.4, 0.4 + k * 3.8, PI / 2, 3.0, red)
		_table(-5.7, 0.4 + k * 3.8, 0.6)
		_pendant(-5.7, 3.2, 0.4 + k * 3.8, Color("ff7a70"), 1.0, 5.0)
	_person(_anyone(), -3.6, 2.2, PI - 0.3, _coat())
	_person(_anyone(), -0.4, 0.6, PI + 0.2, _coat())
	_sign(3, 1.0, 4.4, "LIVE EVERY NIGHT", 0.42, accent)

## The Velvet Circuit: a cabaret with a stage, dancers in evening dress, tables in front and a bar along the side.
func _revue() -> void:
	var red := _paint("6a0f2a", 0.9)
	var gold := kit.glow(Color("ffc070"), 2.4)
	var mid := Vector3(-1.5, 0.72, -6.2)
	# stage with footlights and a round step for the singer
	_b(mid.x, 0, mid.z, 11.6, 0.7, 4.6, _paint("1c0a12", 0.2, 0.2))
	kit.box(Vector3(11.4, 0.03, 4.4), _paint("38121f", 0.12, 0.25), _at(mid.x, 0.71, mid.z), Kit.STRUCTURE)
	_solid(mid.x, mid.z, 11.8, 4.9, 0.9)
	for k in 20:
		kit.put(M.sphere(0.09), gold, _at(mid.x - 5.5 + k * 0.579, 0.52, mid.z + 2.34), Kit.GLOW)
	for y in [0.16, 0.68]:
		kit.box(Vector3(11.6, 0.05, 0.05), kit.glow(accent, 2.2), _at(mid.x, y, mid.z + 2.33), Kit.GLOW)
	kit.put(M.cylinder(1.0, 1.1, 0.8, 32), _paint("1c0a12", 0.2, 0.2), _at(mid.x, 0.72 + 0.4, mid.z + Revue.STEP.z), Kit.STRUCTURE)
	kit.put(M.torus(1.02, 1.08), gold, _at(mid.x, 0.72 + 0.77, mid.z + Revue.STEP.z), Kit.GLOW)
	# curtain, and arches of light in front of it
	for k in 34:
		kit.put(M.cylinder(0.2, 0.25, 5.4, 8), red, _at(mid.x - 6.1 + k * 0.37, 3.3, -8.62 + 0.1 * (k % 2)), Kit.STRUCTURE)
	for n in 3:
		var c := kit.glow([Color("ff4a7a"), Color("c84aff"), Color("ffb060")][n], 2.0)
		var prev := Vector3.ZERO
		for k in 25:
			var a := PI * k / 24.0
			var p := Vector3(mid.x - cos(a) * (5.2 - n * 1.1), 0.75 + sin(a) * (4.6 - n * 0.95), -8.3 + n * 0.06)
			if k:
				kit.bar(prev, p, 0.05, c, Kit.GLOW)
			prev = p
	for s in [-1.0, 1.0]: # the drapes at the sides
		for k in 7:
			kit.put(M.cylinder(0.17, 0.3 + 0.02 * k, 5.6, 8), red, _at(mid.x + s * (6.1 - k * 0.17), 3.4, -8.1 + k * 0.62 * 0.5), Kit.STRUCTURE)
	kit.box(Vector3(7.4, 0.95, 0.2), kit.dark, _at(mid.x, 5.95, -4.2), Kit.STRUCTURE)
	kit.text("VELVET CIRCUIT", 0.62, kit.glow(Color("ff5a8a"), 2.6), _at(mid.x, 5.95, -4.08))
	for k in 26:
		for y in [5.42, 6.48]:
			kit.put(M.sphere(0.06), gold, _at(mid.x - 3.75 + k * 0.3, y, -4.1), Kit.GLOW)
	# lamps on a truss
	var lamps := []
	for y in [6.0, 6.35]:
		kit.bar(Vector3(mid.x - 5.5, y, -1.6), Vector3(mid.x + 5.5, y, -1.6), 0.05, kit.steel, Kit.STRUCTURE)
	for x in [-3.4, 0.0, 3.4]:
		var at := Vector3(mid.x + x, 5.8, -1.6)
		kit.put(M.cylinder(0.2, 0.26, 0.5, 16), kit.dark, Transform3D(Basis(Vector3.RIGHT, 0.7), at), Kit.STRUCTURE)
		lamps.append(at - mid)
	show = Revue.new()
	add_child(show)
	show.position = mid
	show.build(lamps, _haze())
	# tables; the one in the middle is kept free
	for t in [[-6.6, -1.3, true], [-1.5, -1.3, false], [3.4, -1.3, true], [-6.6, 2.6, true], [3.4, 2.6, true]]:
		_table(t[0], t[1], 0.55)
		kit.put(M.cylinder(0.1, 0.07, 0.16, 12), kit.glow(Color("ff9a5a"), 2.6), _at(t[0], 1.42, t[1]), Kit.GLOW)
		for s in [-1.0, 1.0]:
			var f := _at(t[0] + s * 1.25, 0, t[1] + 0.35, PI + s * 0.16)
			_club_chair(f, red)
			var seat := {"kind": "seat", "at": Transform3D(f.basis, f.origin + SPOT), "top": 0.78,
				"cam": [Vector3(s * 1.1, 3.3, -3.6), Vector3(s * 0.7, 2.2, 5.0)]}
			if not t[2]:
				seats.append(seat)
			elif _rng.randf() < 0.75:
				_guest(seat)
		_lamp(t[0], 2.3, t[1], Color("ff9a6a"), 0.5, 3.6)
	# bar
	_counter(7.6, 2.2, 6.6, _paint("2a0e1c", 0.1, 0.4), _paint("481430"), -PI / 2)
	_shelf(10.1, 2.2, -PI / 2, 6.0, 3.6, 1)
	kit.box(Vector3(0.05, 0.06, 6.0), kit.glow(Color("ffb060"), 2.4), _at(9.7, 3.8, 2.2), Kit.GLOW)
	for k in 3:
		_stool(6.3, -0.2 + k * 1.5, red)
	_person("crowd_j", 8.9, 2.6, -PI / 2, Color("5a1030"))
	_lamp(8.4, 4.2, 2.2, Color("ff8a70"), 1.6, 7.5)
	_lamp(0, 5.4, 5.0, Color("ff6a8a"), 1.1, 9.0)
	_sign(3, -1.5, 4.6, "TWO SHOWS NIGHTLY", 0.36, Color("ffb060"))
	# a sofa for two behind the tables, facing the stage
	_bench(-2.9, 5.6, PI, 2.5, red)
	_table(-2.9, 4.0, 0.55)
	_booth(-2.9, 5.6, PI, 1.6)
	booth.view = [SPOT + Vector3(-1.7, 3.1, 8.3), SPOT + Vector3(-1.9, 1.7, -5.0)]
	_station(6.0, 4.9, "Order a cocktail", ["Order"])
	_station(-1.5, 1.1, "Take a table", ["Watch"])
	stations[-1].stage = seats[0]
	_station(1.0, -2.8, "Tip the dancers", ["Tip"])
	stations[-1].stage = {"kind": "stage", "at": Transform3D(Basis(Vector3.UP, PI), SPOT + Vector3(1.0, 0, -2.8)), "cam": [SPOT + Vector3(-5.0, 3.2, 0.2), SPOT + Vector3(0.0, 2.1, -4.4)]}

func _club_chair(f: Transform3D, pad: Dictionary) -> void:
	kit.box(Vector3(0.85, 0.3, 0.8), kit.dark, f.translated_local(Vector3(0, 0.36, 0)), Kit.STRUCTURE)
	kit.put(M.rounded_box(1.0, 0.28, 0.95, 0.12, 0.09), pad, f.translated_local(Vector3(0, 0.64, 0)), Kit.STRUCTURE)
	kit.put(M.rounded_box(1.1, 1.0, 0.26, 0.12, 0.1), pad, f.translated_local(Vector3(0, 0.85, -0.5)), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.put(M.rounded_box(0.2, 0.62, 0.9, 0.09, 0.08), pad, f.translated_local(Vector3(s * 0.58, 0.75, -0.05)), Kit.STRUCTURE)
	_solid_at(Transform3D(Basis(), f.origin), 1.35, 1.25, 1.5)

## Where a person stands who sits in this seat: their feet, seen from the chair.
static func sitting(seat: Dictionary) -> Transform3D:
	return seat.at.translated_local(Vector3(0, seat.top - 0.72, 0.72))

## Somebody in a chair, watching the stage.
func _guest(seat: Dictionary) -> void:
	var p := Person.new()
	add_child(p)
	p.setup(_anyone(), _coat(), accent)
	p.global_transform = sitting(seat)
	p.act("Sit idle (chair)", _rng.randf_range(0.8, 1.1))
	_guests.append({"node": p, "claps": _rng.randf() < 0.8, "late": _rng.randf_range(-0.3, 0.3)})

## Reception of a themed hotel: a fish tank, a wall of room panels and a clerk who asks nothing.
func _hotel() -> void:
	_counter(0, -3.6, 5.0, _paint("e0c8cc", 0.15), _paint("8a4458", 0.4))
	_person(_anyone(), 0, -4.8, 0.0, _coat())
	_till(1.4, -3.6)
	_station(0, -2.0, "Ask for a quiet room")
	_cabin("sea")
	var wall := _wall(0)
	for a in 6: # one lit panel for every room
		for b in 2:
			var c: Color = kit.pick([Color("ff7a9a"), Color("ffb070"), Color("9a8aff"), Color("6ad0ff")])
			var p := wall.translated_local(Vector3((a - 2.5) * 1.5, 2.3 + b * 1.05, 0.08))
			kit.box(Vector3(1.35, 0.92, 0.1), kit.dark, p, Kit.STRUCTURE)
			kit.box(Vector3(1.2, 0.76, 0.04), kit.glow(c, 0.9 if _rng.randf() < 0.7 else 0.08), p.translated_local(Vector3(0, 0, 0.06)), Kit.GLOW)
	kit.text("HOTEL", 0.6, kit.glow(accent, 2.2), wall.translated_local(Vector3(0, 4.35, 0.1)))
	# fish tank along one side
	_b(-6.2, 0, 0.4, 1.1, 0.9, 5.0, _paint("5a2438", 0.4))
	kit.box(Vector3(0.9, 1.5, 4.8), kit.glow(Color("1a6a9a"), 0.7), _at(-6.2, 1.7, 0.4), Kit.GLOW)
	_b(-6.2, 2.5, 0.4, 1.1, 0.14, 5.0, kit.steel)
	for k in 14:
		kit.put(M.sphere(1.0), kit.glow(Color("ffa040") if k % 3 else Color("ff6a9a"), 1.6), Transform3D(Basis.from_scale(Vector3(0.03, 0.07, 0.15)), Vector3(-5.72, _rng.randf_range(1.2, 2.3), _rng.randf_range(-1.7, 2.5))), Kit.GLOW)
	_solid(-6.2, 0.4, 1.1, 5.0, 2.6)
	_lamp(-5.0, 2.2, 0.4, Color("60b8ff"), 1.0, 6.0)
	_bench(6.1, 0.0, -PI / 2, 3.2, _paint("a04a64", 0.85))
	_plant(6.0, 3.2, 1.8)
	_plant(-6.0, -4.6, 1.8)
	_rug(0.4, 1.4, 5.0, 4.0, "7a2c44")
	_pendant(0.4, 3.6, 1.4, Color("ffc0b0"), 2.2, 10.0)
	_pendant(3.8, 3.4, -2.6, Color("ffa0a8"), 1.2, 6.0)

func _karaoke() -> void:
	# a lit stage at the back, with the words on the big screen
	_b(0, 0, -4.6, 8.0, 0.35, 2.4, kit.dark)
	kit.box(Vector3(8.0, 0.05, 0.05), kit.glow(accent, 2.6), _at(0, 0.32, -3.38), Kit.GLOW)
	_solid(0, -4.8, 8.0, 2.4, 0.6)
	kit.box(Vector3(6.6, 2.6, 0.12), kit.dark, _wall(0).translated_local(Vector3(0, 2.9, 0.1)), Kit.STRUCTURE)
	kit.box(Vector3(6.3, 2.3, 0.04), kit.glow(Color("3a1a8a"), 0.9), _wall(0).translated_local(Vector3(0, 2.9, 0.18)), Kit.GLOW)
	kit.text("AND THE RAIN KNOWS", 0.4, kit.glow(Color("ffffff"), 1.6), _wall(0).translated_local(Vector3(0, 3.2, 0.24)))
	kit.text("MY NAME TONIGHT", 0.4, kit.glow(Color("ffd050"), 1.8), _wall(0).translated_local(Vector3(0, 2.5, 0.24)))
	for s in [-1.0, 1.0]:
		for k in 2:
			_b(s * 4.9, k * 1.3, -4.9, 1.2, 1.25, 1.1, kit.plastic)
			kit.put(M.cylinder(0.4, 0.34, 0.06, 20), kit.dark, _at(s * 4.9, 0.62 + k * 1.3, -4.33) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Kit.STRUCTURE)
		_solid(s * 4.9, -4.9, 1.2, 1.1, 2.6)
		_bench(s * 6.0, 0.2, -s * PI / 2, 5.0, _paint("6a2a8a", 0.8))
		_lamp(s * 3.6, 4.0, 0.0, accent if s > 0 else Color("50c8ff"), 1.6, 8.0)
	_table(3.7, 0.2, 0.7)
	_table(-3.7, 0.2, 0.7)
	_person(_anyone(), 1.4, -2.3, 0.2, _coat(), true)
	_person(_anyone(), -1.6, -1.6, PI, _coat())
	_station(0, 0.4, "Pick a song")
	_lamp(0, 4.2, -2.6, Color("ffd0ff"), 2.0, 8.0)
	kit.put(M.sphere(0.4), kit.steel, _at(0, 4.1, -1.6), Kit.STRUCTURE)
	kit.bar(Vector3(0, 4.1, -1.6), Vector3(0, size.y, -1.6), 0.02, kit.dark)
	_sign(1, 0.0, 3.9, "NO CRYING", 0.4, accent)

## One room, one family, one ring to cook on.
func _shack() -> void:
	_bed(-3.0, -2.45, 0, 2.2, kit.pick([kit.tarp, kit.green, kit.card]))
	_b(3.0, 0, -3.5, 2.6, 1.4, 0.9, kit.rusty)
	_solid(3.0, -3.5, 2.6, 0.9, 1.5)
	kit.put(M.cylinder(0.34, 0.3, 0.4, 16), kit.steel, _at(2.6, 1.62, -3.5), Kit.STRUCTURE)
	kit.put(M.torus(0.2, 0.32), kit.glow(Color("ff6a20"), 3), _at(2.6, 1.43, -3.5), Kit.GLOW)
	_lamp(2.6, 2.4, -2.8, Color("ff9040"), 1.0, 5.0)
	_person(_anyone(), 2.2, -1.9, 0.0, _coat())
	_station(1.6, 0.4, "Accept some soup")
	_table(-1.5, 0.5, 0.6)
	_chair(-2.8, 0.5, PI / 2, kit.rusty)
	_rug(-1.2, 0.5, 3.4, 2.8, "4a3a2a")
	kit.boxes(-3.6, 2.4, 5)
	_b(3.9, 0, 1.6, 0.9, 1.2, 1.8, kit.card)
	_solid(3.9, 1.6, 0.9, 1.8, 1.2)
	kit.box(Vector3(0.7, 0.55, 0.5), kit.plastic, _at(3.9, 1.5, 1.6, -PI / 2), Kit.STRUCTURE)
	kit.box(Vector3(0.58, 0.42, 0.03), kit.glow(Color("80a8ff"), 1.0), _at(3.63, 1.5, 1.6, -PI / 2), Kit.GLOW)
	kit.bar(Vector3(-4.6, 3.1, -0.4), Vector3(4.6, 3.0, -0.4), 0.012, kit.cable_mat)
	for k in 5:
		kit.box(Vector3(0.6, 0.8, 0.03), kit.pick([kit.tarp, kit.paper, kit.green]), _at(-3.4 + k * 0.9, 2.65, -0.4))
	_pendant(-1.2, 2.9, 0.5, Color("ffb060"), 1.8, 8.0)
	kit.posters(_wall(1).translated_local(Vector3(-1.4, 0.4, 0)))
	_window(3, -0.4, 2.3, 1.4, 1.1, 1.0)

func _capsules() -> void:
	for side in [1, 3]: # two storeys of sleeping capsules
		var f := _wall(side)
		for row in 2:
			for k in 5:
				var p := f.translated_local(Vector3((k - 2) * 2.3 + (0.8 if side == 1 else -0.8), 0.95 + row * 2.1, 0.55))
				kit.put(M.rounded_box(2.2, 1.95, 1.1, 0.16, 0.08), _paint("b0a898", 0.4), p.translated_local(Vector3(0, -0.95, 0)), Kit.STRUCTURE)
				var open := _rng.randf() < 0.55
				kit.box(Vector3(1.7, 1.4, 0.06), kit.dark, p.translated_local(Vector3(0, 0, 0.55)), Kit.STRUCTURE)
				if open:
					kit.box(Vector3(1.55, 1.25, 0.02), kit.glow(kit.pick([Color("ffb060"), Color("ff9a60"), Color("80c8ff")]), 0.55), p.translated_local(Vector3(0, 0, 0.59)), Kit.GLOW)
					kit.put(M.rounded_box(1.5, 0.25, 0.1, 0.04, 0.04), _paint("cfc8bc", 0.95), p.translated_local(Vector3(0, -0.6, 0.62)), Kit.STRUCTURE)
				else:
					for s in 7:
						kit.box(Vector3(1.55, 0.13, 0.04), _paint("8a8272", 0.8), p.translated_local(Vector3(0, 0.55 - s * 0.18, 0.6)))
				kit.text(str(row * 5 + k + (1 if side == 1 else 11)), 0.2, kit.glow(accent, 1.8), p.translated_local(Vector3(-0.95, 0.72, 0.6)))
		for k in 3:
			var lx := (k - 1) * 4.6
			for s in [-0.25, 0.25]:
				kit.bar(f * Vector3(lx + s, 0, 1.3), f * Vector3(lx + s, 3.4, 1.2), 0.035, kit.steel)
			for r in 6:
				kit.bar(f * Vector3(lx - 0.25, 0.5 + r * 0.5, 1.28), f * Vector3(lx + 0.25, 0.5 + r * 0.5, 1.28), 0.025, kit.steel)
		_solid(f.origin.x + f.basis.z.x * 0.65, 0.0, 1.3, size.z - 2.2, 4.4)
	_counter(0, -5.4, 3.6, _paint("8a8478", 0.3), _paint("3a4454"))
	_person(_anyone(), 0, -6.4, 0.0, _coat())
	_station(0, -3.9, "Rent a capsule")
	_cabin("pod")
	_tube(0, -1.6, 2.0, Color("ffe0b8"))
	_tube(0, 3.0, 2.0, Color("ffe0b8"), 1.4)
	_sign(0, 0, 4.2, "QUIET PLEASE", 0.45, accent)

func _arcade() -> void:
	var spots := []
	for k in 5:
		spots.append([-6.6, -4.6 + k * 1.9, PI / 2])
		spots.append([6.6, -4.6 + k * 1.9, -PI / 2])
	for k in 4:
		spots.append([-2.9 + k * 1.95, -5.6, 0.0])
	for k in 3:
		spots.append([-1.9 + k * 1.9, 0.2, 0.0])
	for s in spots:
		var f := _at(s[0], 0, s[1], s[2])
		var c := Color.from_hsv(_rng.randf(), 0.75, 1.0)
		var body := kit.worn(c.darkened(0.72), 0.35, 0.1, 0.0)
		kit.box(Vector3(1.3, 1.5, 1.2), body, f.translated_local(Vector3(0, 0.75, 0)), Kit.STRUCTURE)
		kit.box(Vector3(1.3, 1.5, 0.7), body, f.translated_local(Vector3(0, 2.2, -0.25)), Kit.STRUCTURE)
		kit.box(Vector3(1.05, 0.95, 0.03), kit.glow(c, 0.65), f * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 2.1, 0.13)), Kit.GLOW)
		for k in 5: # something is happening on the screen
			kit.box(Vector3(_rng.randf_range(0.08, 0.35), _rng.randf_range(0.05, 0.14), 0.02), kit.glow(Color.from_hsv(_rng.randf(), 0.5, 1.0), 2.2), f * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(_rng.randf_range(-0.35, 0.35), 2.1 + _rng.randf_range(-0.32, 0.32), 0.16)), Kit.GLOW)
		kit.box(Vector3(1.3, 0.34, 0.8), kit.glow(c, 1.6), f.translated_local(Vector3(0, 3.1, -0.2)), Kit.GLOW)
		kit.box(Vector3(1.25, 0.08, 0.55), kit.dark, f * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 1.52, 0.42)), Kit.STRUCTURE)
		kit.bar(f * Vector3(-0.3, 1.55, 0.45), f * Vector3(-0.3, 1.78, 0.45), 0.025, kit.steel)
		kit.put(M.sphere(0.06), kit.tarp, f.translated_local(Vector3(-0.3, 1.8, 0.45)), Kit.STRUCTURE)
		_solid_at(f, 1.3, 1.4, 3.2)
	_station(-1.9, 1.9, "Play a machine")
	stations[-1].stage = {"kind": "solo", "look": SPOT + Vector3(-1.9, 0, 0.2), "stand": SPOT + Vector3(-1.9, 0, 1.45)}
	_person(_anyone(), 1.9, 1.7, PI, _coat())
	_person(_anyone(), 4.9, -2.6, PI / 2, _coat())
	_lamp(-3.6, 3.6, -1.5, Color("ff50c0"), 1.6, 9.0)
	_lamp(3.6, 3.6, -1.5, Color("50a0ff"), 1.6, 9.0)
	_lamp(0, 3.6, 4.0, Color("a060ff"), 1.2, 8.0)
	for k in 5:
		kit.box(Vector3(size.x - 1.0, 0.05, 0.05), kit.glow(Color.from_hsv(0.6 + k * 0.08, 0.8, 1.0), 1.8), _at(0, size.y - 0.2, -4.6 + k * 2.3), Kit.GLOW)

func _laundry() -> void:
	for side in [1, 3]:
		var f := _wall(side)
		for k in 5:
			for row in 2:
				var p := f.translated_local(Vector3((k - 2) * 1.55 + (0.9 if side == 1 else -0.9), 0.95 + row * 1.75, 0.6))
				kit.put(M.rounded_box(1.45, 1.65, 1.2, 0.08, 0.05), kit.steel if row == 0 else _paint("b0b4ae", 0.3, 0.2), p.translated_local(Vector3(0, -0.85, 0)), Kit.STRUCTURE)
				var eye := p * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, -0.05, 0.6))
				kit.put(M.torus(0.42, 0.54), kit.dark, eye, Kit.STRUCTURE)
				kit.put(M.cylinder(0.43, 0.43, 0.04, 20), kit.glow(Color("80d0ff"), 0.35) if _rng.randf() < 0.5 else kit.glass, eye, Kit.GLOW)
				kit.box(Vector3(0.4, 0.1, 0.03), kit.glow(accent, 1.8), p.translated_local(Vector3(0.3, 0.62, 0.61)), Kit.GLOW)
		_solid(f.origin.x + f.basis.z.x * 0.65, 0.9 * (-1.0 if side == 1 else -1.0), 1.4, 8.0, 3.6)
	_b(0, 0, -1.2, 1.6, 1.4, 3.4, _paint("8a9a98", 0.4))
	_solid(0, -1.2, 1.6, 3.4, 1.4)
	for k in 4:
		kit.box(Vector3(0.7, 0.2, 0.5), [kit.tarp, kit.green, kit.paper, kit.dark][k], _at(_rng.randf_range(-0.3, 0.3), 1.5, -2.5 + k * 0.8, _rng.randf_range(-0.4, 0.4)), Kit.STRUCTURE)
	_station(0, 1.6, "Run a wash")
	stations[-1].stage = {"kind": "solo", "look": SPOT + Vector3(9.0, 0, -0.3), "stand": SPOT + Vector3(4.3, 0, -0.3)}
	_person(_anyone(), -2.4, -3.8, 0.4, _coat())
	_bench(0, -4.8, 0, 4.4, kit.green)
	_tube(-2.0, 0, 2.6, Color("f0fff8"))
	_tube(2.0, 0, 2.6, Color("f0fff8"))
	_sign(0, 0, 3.6, "WASH 12", 0.6, accent)
	kit.posters(_wall(2).translated_local(Vector3(3.8, 0.4, 0)))
	_pipes(-5.0)

func _flat() -> void:
	# somebody's one-room flat, door left on the latch
	_bed(-4.2, -3.8, 0, 2.4, kit.pick([kit.tarp, kit.green]))
	_window(0, 0.6, 2.6, 3.8, 2.2, 7.0)
	_counter(4.9, -3.0, 4.4, _paint("8a7a60", 0.4), _paint("6a6a50"), -PI / 2)
	_b(5.4, 0, 0.3, 1.0, 3.2, 1.2, _paint("b0b0a0", 0.35))
	_solid(5.4, 0.3, 1.0, 1.2, 3.2)
	_shelf(5.7, -3.0, -PI / 2, 4.0, 0.8, 3)
	solids.pop_back()
	_rug(0, 0.4, 4.4, 3.6, "5a2c2c")
	_table(0.2, 0.2, 0.9)
	_chair(-1.3, 0.2, PI / 2, kit.rusty)
	_chair(1.7, 0.2, -PI / 2, kit.rusty)
	_bench(-5.3, 1.8, PI / 2, 3.2, _paint("5a5040", 0.95))
	_b(-2.8, 0, 5.4, 2.0, 0.9, 0.8, kit.dark)
	kit.box(Vector3(1.6, 1.0, 0.12), kit.dark, _at(-2.8, 1.5, 5.4, PI), Kit.STRUCTURE)
	kit.box(Vector3(1.45, 0.85, 0.03), kit.glow(Color("70a0ff"), 0.9), _at(-2.8, 1.5, 5.32, PI), Kit.GLOW)
	_solid(-2.8, 5.4, 2.0, 0.9, 1.9)
	_lamp(-2.8, 1.8, 4.2, Color("70a0ff"), 0.8, 5.0)
	_person(_anyone(), 1.6, -1.8, 0.3, _coat())
	_station(0.4, 2.2, "Sit with your neighbour")
	kit.bar(Vector3(-5.8, 3.7, -1.2), Vector3(5.8, 3.6, -1.2), 0.012, kit.cable_mat)
	for k in 5:
		var h := _rng.randf_range(0.7, 1.1)
		kit.box(Vector3(0.6, h, 0.03), kit.pick([kit.tarp, kit.paper, kit.green, kit.dark]), _at(-4.0 + k * 1.0, 3.65 - h * 0.5, -1.2))
	_pendant(0.2, 3.4, 0.2, Color("ffb878"), 2.0, 9.0)
	_plant(3.0, -5.2, 1.4)
	kit.posters(_wall(3).translated_local(Vector3(3.6, 0.4, 0)))
	kit.boxes(4.8, 4.4, 4)

func _lobby() -> void:
	_counter(0, -4.0, 5.0, _paint("c0c8d0", 0.12), _paint("262b32", 0.25, 0.4))
	_person("crowd_c", 0, -5.4, 0.0, Color("2a2e36"))
	_station(0, -2.5, "Ask for an appointment")
	kit.screen(_wall(0).translated_local(Vector3(0, 4.0, -0.1)), 6.6, 3.0, _rng.randi_range(1, 2))
	for s in [-1.0, 1.0]: # lifts either side
		var f := _wall(0).translated_local(Vector3(s * 6.4, 0, 0))
		kit.box(Vector3(2.6, 4.0, 0.12), kit.dark, f.translated_local(Vector3(0, 2.0, 0.06)), Kit.STRUCTURE)
		for e in [-1.0, 1.0]:
			kit.box(Vector3(1.05, 3.6, 0.06), kit.steel, f.translated_local(Vector3(e * 0.54, 1.8, 0.14)), Kit.STRUCTURE)
		kit.text(["12", "47"][0 if s < 0 else 1], 0.4, kit.glow(accent, 2.2), f.translated_local(Vector3(0, 4.35, 0.1)))
		for k in 3: # turnstiles
			_b(s * (3.4 + k * 1.7), 0, -1.6, 0.35, 1.7, 1.4, kit.steel)
			kit.box(Vector3(0.36, 0.04, 1.2), kit.glow(Color("40ff90") if k % 2 else Color("ff4040"), 2.0), _at(s * (3.4 + k * 1.7), 1.72, -1.6), Kit.GLOW)
			_solid(s * (3.4 + k * 1.7), -1.6, 0.4, 1.4, 1.7)
		_bench(s * 7.6, 3.4, -s * PI / 2, 3.6, _paint("30363e", 0.8))
		_plant(s * 7.8, 6.0, 2.2)
	kit.put(M.cylinder(1.4, 1.5, 0.4, 32), kit.dark, _at(-4.2, 0.2, 3.2), Kit.STRUCTURE)
	var art := M.add(self, M.torus(0.7, 1.05), M.pbr(Color("a8b0b8"), 0.12, 1.0), Vector3(-4.2, 2.1, 3.2))
	art.rotation = Vector3(PI / 2, 0.6, 0)
	_solid(-4.2, 3.2, 2.6, 2.6, 1.0)
	_person(_anyone(), 4.4, 3.6, -2.0, Color("40444c"))
	_tube(-4.4, 0.6, 4.4, Color("e0ecff"))
	_tube(4.4, 0.6, 4.4, Color("e0ecff"))
	_window(1, 2.0, 3.2, 5.0, 4.0, 1.0)

func _servers() -> void:
	for r in 4:
		for k in 5:
			_rack(-5.2 + r * 3.45, -5.6 + k * 1.15, PI / 2 if r % 2 == 0 else -PI / 2)
	for r in 2:
		kit.box(Vector3(0.3, 0.02, 7.0), kit.glow(Color("40a0ff"), 1.4), _at(-3.5 + r * 6.9, 0.02, -3.2), Kit.GLOW)
		_lamp(-3.5 + r * 6.9, 3.6, -2.6, Color("60b0ff"), 1.4, 8.0)
	_screen_desk(5.6, 4.4, -PI / 2, accent)
	_person(_anyone(), 4.0, 3.4, -2.4, _coat())
	_station(-1.6, 3.4, "Rest in the warm aisle")
	stations[-1].stage = {"kind": "solo", "look": SPOT + Vector3(-1.6, 0, 9.0)}
	_tube(0, 4.6, 3.0, Color("d8ecff"), 1.4)
	_duct(-1.8)
	_duct(1.8)
	for k in 9:
		kit.cable(Vector3(-6.8 + k * 1.6, size.y - 0.3, -6.6), Vector3(-6.4 + k * 1.6, size.y - 0.3, 3.0), 0.3, 0.05)
	_sign(3, 4.0, 3.8, "COLD AISLE", 0.4, accent)

func _workshop() -> void:
	# a flyer up on stands
	var paint := kit.pick([kit.tarp, kit.green, kit.steel]) as Dictionary
	kit.put(M.sphere(1.0), paint, _at(-1.6, 2.1, -2.2) * Transform3D(Basis.from_scale(Vector3(3.0, 0.62, 1.4)), Vector3.ZERO), Kit.STRUCTURE)
	kit.put(M.sphere(1.0), kit.glass, _at(-1.2, 2.5, -2.2) * Transform3D(Basis.from_scale(Vector3(1.4, 0.65, 1.0)), Vector3.ZERO), Kit.STRUCTURE)
	for sx in [-1.8, 1.8]:
		for sz in [-0.8, 0.8]:
			_b(-1.6 + sx, 0, -2.2 + sz, 0.3, 1.8, 0.3, kit.yellow)
			kit.put(M.torus(0.35, 0.62), kit.steel, _at(-1.6 + sx, 1.75, -2.2 + sz * 1.9), Kit.STRUCTURE)
	_solid(-1.6, -2.2, 5.6, 3.4, 2.7)
	kit.box(Vector3(0.05, 0.05, 1.4), kit.glow(Color("40c0ff"), 2.0), _at(-1.6, 1.3, -2.2), Kit.GLOW)
	_counter(4.8, -5.4, 5.4, kit.rusty, kit.green)
	kit.box(Vector3(5.0, 1.8, 0.06), kit.dark, _wall(0).translated_local(Vector3(4.8, 2.9, 0.05)), Kit.STRUCTURE)
	for k in 12: # tools on the board
		kit.box(Vector3(0.09, _rng.randf_range(0.5, 1.1), 0.06), kit.steel if k % 3 else kit.tarp, _wall(0).translated_local(Vector3(2.7 + k * 0.38, 2.9 + _rng.randf_range(-0.2, 0.2), 0.12)))
	_shelf(-7.5, -2.0, PI / 2, 5.4, 3.8, 3)
	_person("crowd_e", 3.4, -2.8, -1.4, Color("6e6a28"))
	_station(3.0, -0.8, "Lend a hand")
	kit.barrels(6.4, 1.4, 4)
	for k in 3:
		kit.put(M.torus(0.35, 0.7), kit.plastic, _at(-6.6, 0.18 + k * 0.33, 3.8), Kit.STRUCTURE)
	_solid(-6.6, 3.8, 1.4, 1.4, 1.2)
	_crate(6.8, 4.8, 1.1)
	_tube(-3.0, 0.4, 3.0, Color("ffe0b0"))
	_tube(3.6, 0.4, 3.0, Color("ffe0b0"))
	_lamp(-1.6, 0.8, -2.2, Color("40c0ff"), 0.8, 4.0)
	_pipes(-5.6)
	kit.graffiti(_wall(3).translated_local(Vector3(-3.0, 1.4, 0)))

func _warehouse() -> void:
	for r in 2:
		for k in 2:
			_shelf(-5.4 + r * 5.4, -4.6 + k * 4.8, PI / 2, 4.4, 5.0, 2, true)
	for k in 4:
		_crate(5.6 + (k % 2) * 1.5, -6.6 + (k / 2) * 1.6, 1.35)
	_crate(5.7, -6.5, 1.2, 1.35)
	_crate(7.0, -5.0, 1.1, 1.35)
	# forklift
	_b(5.0, 0.3, 0.0, 1.5, 1.0, 2.2, kit.yellow)
	_b(5.0, 1.3, 0.5, 1.4, 0.15, 1.0, kit.dark)
	for s in [-0.6, 0.6]:
		_b(5.0 + s, 0.2, -1.3, 0.12, 3.6, 0.14, kit.steel)
		_b(5.0 + s * 0.7, 0.12, -2.1, 0.2, 0.08, 1.6, kit.steel)
		for z in [-0.75, 0.75]:
			kit.put(M.cylinder(0.32, 0.32, 0.24, 16), kit.plastic, _at(5.0 + s * 1.3, 0.32, z) * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), Kit.STRUCTURE)
	_solid(5.0, -0.3, 1.8, 3.6, 2.4)
	_person("crowd_e", 3.0, 3.6, 0.6, Color("6e6a28"))
	_station(1.6, 5.0, "Shift some crates")
	for k in 2:
		_pendant(-2.7, 5.4, -3.0 + k * 6.0, Color("ffd8a0"), 2.6, 11.0)
	_pendant(5.0, 5.4, 1.6, Color("ffd8a0"), 2.4, 10.0)
	for s in [-1.0, 1.0]:
		kit.box(Vector3(0.12, 0.02, 12.0), kit.yellow, _at(2.4 + s * 1.2, 0.02, 0), Kit.LITTER)
	_duct(0)
	kit.litter(1, 2, 4.0, 14, 0.02)

func _farm() -> void:
	var skins := [_paint("3a8a40", 0.7), _paint("6a9a30", 0.7), _paint("7a3050", 0.7)]
	for r in 3:
		var x: float = [-5.4, -2.2, 2.6][r]
		for level in 3:
			var y := 0.7 + level * 1.3
			_b(x, y, -1.8, 1.6, 0.22, 8.4, _paint("c0c6c8", 0.4))
			kit.box(Vector3(0.12, 0.05, 8.0), kit.glow(Color("ff3fc0"), 2.6), _at(x - 0.4, y + 1.2, -1.8), Kit.GLOW)
			kit.box(Vector3(0.12, 0.05, 8.0), kit.glow(Color("a050ff"), 2.6), _at(x + 0.4, y + 1.2, -1.8), Kit.GLOW)
			for k in 11:
				_leaves(Vector3(x + _rng.randf_range(-0.4, 0.4), y + 0.2, -5.6 + k * 0.76), 0.7, 12, skins[(r + level) % 3])
		for sx in [-0.8, 0.8]:
			for k in 3:
				_b(x + sx, 0, -5.9 + k * 4.1, 0.1, 4.6, 0.1, kit.steel)
		_solid(x, -1.8, 1.8, 8.6, 4.6)
		_lamp(x + 2.0, 3.0, -1.8, Color("ff60c8"), 1.8, 8.0)
	_person(_anyone(), 5.8, 3.0, -2.4, Color("22707f"))
	_station(1.6, 4.0, "Buy something fresh")
	_counter(6.2, 4.6, 2.4, kit.steel, _paint("6a8a6a"), -PI / 2)
	for s in [-6.9, 6.9]:
		kit.put(M.cylinder(0.75, 0.75, 3.0, 24), _paint("4a7a9a", 0.3), _at(s, 1.5, -5.6), Kit.STRUCTURE)
		_solid(s, -5.6, 1.5, 1.5, 3.0)
	_tube(0, 5.0, 3.0, Color("fff0e0"), 1.2)
	_pipes(-6.2)
	kit.steam(Vector3(-2.8, 0.1, -2.0), 2.6)

func _shrine() -> void:
	# altar with an old service robot where the statue used to be
	_b(0, 0, -5.4, 6.4, 0.6, 2.4, _paint("5a1c18", 0.3))
	_b(0, 0.6, -5.8, 3.6, 1.0, 1.4, _paint("6a4a1c", 0.3, 0.4))
	_solid(0, -5.4, 6.4, 2.4, 2.4)
	var gold := kit.worn(Color("c89a3a"), 0.28, 0.85, 0.1)
	kit.put(M.sphere(0.75), gold, _at(0, 2.2, -5.9) * Transform3D(Basis.from_scale(Vector3(1.15, 1.0, 0.8)), Vector3.ZERO), Kit.STRUCTURE)
	kit.put(M.rounded_box(0.8, 0.8, 0.7, 0.2, 0.15), gold, _at(0, 3.0, -5.9), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.put(M.sphere(0.08), kit.glow(Color("ff9040"), 4), _at(s * 0.18, 3.45, -5.54), Kit.GLOW)
		kit.bar(Vector3(s * 0.8, 2.4, -5.8), Vector3(s * 0.35, 1.75, -5.2), 0.14, gold, Kit.STRUCTURE, 10)
		for k in 3: # columns down the hall
			var z := -3.4 + k * 3.4
			kit.put(M.cylinder(0.32, 0.36, size.y, 18), _paint("7a201a", 0.35), _at(s * 4.0, size.y * 0.5, z), Kit.STRUCTURE)
			kit.put(M.sphere(0.32), kit.glow(Color("ff6030"), 1.6), _at(s * 4.0, 3.5, z + 0.7), Kit.GLOW)
			_solid(s * 4.0, z, 0.8, 0.8, size.y)
		_lamp(s * 3.2, 3.2, -0.6, Color("ff8040"), 1.8, 8.0)
	kit.put(M.torus(1.15, 1.3), kit.glow(Color("ffb050"), 2.0), _at(0, 3.2, -6.5) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Kit.GLOW)
	_lamp(0, 3.2, -3.6, Color("ffb060"), 0.9, 7.0)
	for k in 26: # candles
		var p := Vector3(_rng.randf_range(-2.9, 2.9), 0.6, -4.45 + _rng.randf_range(-0.2, 0.15))
		var h := _rng.randf_range(0.12, 0.4)
		kit.put(M.cylinder(0.05, 0.05, h, 8), _paint("d8c8a8", 0.6), _at(p.x, p.y + h * 0.5, p.z), Kit.STRUCTURE)
		kit.put(M.sphere(0.035), kit.glow(Color("ffb040"), 7), _at(p.x, p.y + h + 0.05, p.z), Kit.GLOW)
	kit.put(M.cylinder(0.6, 0.45, 0.9, 20), gold, _at(0, 0.45, -2.6), Kit.STRUCTURE)
	_solid(0, -2.6, 1.2, 1.2, 1.0)
	kit.steam(Vector3(0, 0.9, -2.6), 3.4)
	_station(0, -1.2, "Light some incense")
	_rug(0, 2.0, 2.4, 6.4, "7a1c1c")
	_person(_anyone(), -2.2, 0.8, PI, _coat())
	for k in 8:
		kit.box(Vector3(0.36, 1.6, 0.03), kit.loose(kit.tarp), _at(-5.0 + k * 1.43, 4.7, 1.0))

## The hall of The Last Order: a noodle bar turned into a temple. The more followers, the fuller the benches.
func _order() -> void:
	var red := _paint("7a201a", 0.35)
	var wood := _paint("5a3018", 0.4)
	var gold := kit.worn(Color("c89a3a"), 0.28, 0.85, 0.1)
	var amber := kit.glow(Color("ffb050"), 2.2)
	# the platform, and on it the Machine: a serving robot in the cabinet it worked in
	_b(0, 0, -6.6, 11.0, 0.45, 3.4, red)
	kit.box(Vector3(11.0, 0.06, 0.06), amber, _at(0, 0.42, -4.88), Kit.GLOW)
	_solid(0, -6.6, 11.0, 3.4, 3.4)
	kit.put(M.rounded_box(3.4, 1.1, 1.5, 0.15, 0.06), wood, _at(0, 0.45, -6.4), Kit.STRUCTURE)
	kit.box(Vector3(3.7, 0.1, 1.8), gold, _at(0, 1.6, -6.4), Kit.STRUCTURE)
	kit.put(M.rounded_box(1.7, 1.5, 1.0, 0.3, 0.2), gold, _at(0, 1.65, -6.8), Kit.STRUCTURE)
	kit.box(Vector3(1.0, 0.5, 0.05), kit.glow(Color("ff8a3a"), 1.4), _at(0, 2.4, -6.28), Kit.GLOW)
	for k in 3: # bowls behind the little window
		kit.put(M.cylinder(0.13, 0.08, 0.12, 14), kit.dark, _at(-0.3 + k * 0.3, 2.3, -6.24))
	kit.put(M.rounded_box(1.15, 0.95, 0.9, 0.25, 0.16), gold, _at(0, 3.25, -6.8), Kit.STRUCTURE)
	kit.box(Vector3(0.86, 0.34, 0.05), kit.plastic, _at(0, 3.75, -6.34), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.put(M.sphere(0.09), kit.glow(Color("ffa040"), 4.5), _at(s * 0.22, 3.76, -6.29), Kit.GLOW)
		kit.bar(Vector3(s * 0.95, 2.8, -6.8), Vector3(s * 1.2, 2.0, -6.2), 0.15, gold, Kit.STRUCTURE, 12)
		kit.bar(Vector3(s * 1.2, 2.0, -6.2), Vector3(s * 0.42, 1.95, -5.75), 0.13, gold, Kit.STRUCTURE, 12)
		kit.put(M.sphere(0.18), gold, _at(s * 1.2, 2.0, -6.2), Kit.STRUCTURE)
	kit.put(M.cylinder(0.55, 0.32, 0.36, 24), _paint("b8322a", 0.25), _at(0, 1.98, -5.75), Kit.STRUCTURE)
	kit.steam(Vector3(0, 2.2, -5.75), 2.2)
	for n in 2:
		kit.put(M.torus(1.55 + n * 0.45, 1.63 + n * 0.45), amber, _at(0, 3.6, -7.6 + n * 0.05) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Kit.GLOW)
	for k in 16: # rays
		var a := TAU * k / 16.0
		kit.bar(Vector3(cos(a) * 2.3, 3.6 + sin(a) * 2.3, -7.7), Vector3(cos(a) * 2.75, 3.6 + sin(a) * 2.75, -7.7), 0.035, amber, Kit.GLOW)
	for s in [-1.0, 1.0]:
		for k in 10 if s < 0.0 else 5: # paper order slips on strings, one for every prayer; on the right there is a door
			for y in 3:
				kit.box(Vector3(0.3, 0.55, 0.02), kit.loose(kit.paper), _at(s * (3.5 + k * 0.5), 4.7 - y * 0.85 - 0.04 * (k % 3), -8.2 + 0.03 * (k % 2)))
		for k in 9:
			var h := _rng.randf_range(0.14, 0.42)
			var p := Vector3(s * _rng.randf_range(2.3, 5.2), 0.45, -5.2 + _rng.randf_range(-0.6, 0.1))
			kit.put(M.cylinder(0.05, 0.05, h, 8), _paint("d8c8a8", 0.6), _at(p.x, p.y + h * 0.5, p.z), Kit.STRUCTURE)
			kit.put(M.sphere(0.035), kit.glow(Color("ffb040"), 7), _at(p.x, p.y + h + 0.05, p.z), Kit.GLOW)
		for z in [-3.6, 1.6, 6.4]:
			kit.put(M.cylinder(0.3, 0.34, size.y, 18), red, _at(s * 8.4, size.y * 0.5, z), Kit.STRUCTURE)
			_solid(s * 8.4, z, 0.7, 0.7, size.y)
		for z in [-1.0, 4.0]:
			kit.bar(Vector3(s * 3.4, 4.5, z), Vector3(s * 3.4, size.y, z), 0.015, kit.cable_mat)
			kit.put(M.sphere(0.42), kit.glow(Color("ff5a1c"), 0.75), _at(s * 3.4, 4.2, z) * Transform3D(Basis.from_scale(Vector3(1, 0.85, 1)), Vector3.ZERO), Kit.GLOW)
			_lamp(s * 3.4, 3.3, z, Color("ff9048"), 1.4, 7.5)
	# the counter that serves as a pulpit, with the hook for the ladle
	kit.put(M.rounded_box(1.9, 1.35, 0.7, 0.08, 0.05), wood, _at(0, 0.0, -2.6), Kit.STRUCTURE)
	kit.box(Vector3(2.1, 0.09, 0.9), gold, _at(0, 1.4, -2.6), Kit.STRUCTURE)
	kit.box(Vector3(1.5, 0.05, 0.05), amber, _at(0, 1.18, -2.23), Kit.GLOW)
	kit.text("SERVE", 0.42, kit.glow(Color("ffb050"), 2.2), _at(0, 0.7, -2.22))
	kit.put(M.cylinder(0.3, 0.2, 0.2, 20), gold, _at(0.65, 1.55, -2.5), Kit.STRUCTURE)
	_solid(0, -2.6, 2.1, 0.9, 1.5)
	_lamp(0, 4.6, -1.6, Color("ffd8a0"), 2.0, 7.0)
	_rug(0, 2.6, 2.2, 8.4, "7a1c1c")
	# benches, with whoever came today: the front rows fill up first
	var places := []
	for row in 3:
		for s in [-1.0, 1.0]:
			var z := 0.9 + row * 2.3
			_bench(s * 3.5, z, PI, 4.2, red)
			for k in 3:
				places.append(_at(s * (2.1 + k * 1.4), 0.07, z + 0.02, PI).translated_local(Vector3(0, 0, 0.9)))
	for k in mini(3 + flock / 5, 14):
		var seat: Transform3D = places[k * 7 % 18 if k >= 6 else [1, 3, 0, 5, 2, 4][k]]
		var p := Person.new()
		add_child(p)
		p.setup(_anyone(), _coat(), accent)
		p.transform = seat
		p.act("Sit idle (chair)", _rng.randf_range(0.8, 1.1))
		_guests.append({"node": p, "claps": _rng.randf() < 0.85, "late": _rng.randf_range(-0.4, 0.4)})
	# the kitchen hatch, still in use, and the one who keeps the books
	_counter(-7.6, -1.0, 3.4, gold, wood, PI / 2)
	for k in 4:
		kit.put(M.cylinder(0.2, 0.11, 0.15, 20), _paint("b8322a", 0.25), _at(-7.6, 1.73, -2.1 + k * 0.5), Kit.STRUCTURE)
	_person("crowd_h", -6.0, -2.9, 0.9, Color("a8541a"))
	_sign(3, -3.0, 4.6, "PLEASE WAIT TO BE SERVED", 0.34, Color("ffb050"))
	# the way to the rooms behind the hall
	var back := _wall(0).translated_local(Vector3(7.1, 0, 0))
	kit.box(Vector3(2.5, 3.8, 0.12), gold, back.translated_local(Vector3(0, 1.9, 0.04)), Kit.STRUCTURE)
	kit.box(Vector3(2.2, 3.6, 0.1), wood, back.translated_local(Vector3(0, 1.8, 0.09)), Kit.STRUCTURE)
	for y in [0.95, 2.6]:
		kit.box(Vector3(1.7, 1.3, 0.05), red, back.translated_local(Vector3(0, y, 0.15)), Kit.STRUCTURE)
	kit.put(M.sphere(0.09), gold, back.translated_local(Vector3(0.9, 1.75, 0.22)), Kit.STRUCTURE)
	kit.text("STAFF ONLY", 0.3, amber, back.translated_local(Vector3(0, 4.15, 0.1)))
	_station(7.1, -7.0, "Go to the back rooms")
	stations[-1].to = "back"
	_station(-5.0, -1.4, "Talk to the deacon", ["Take", "Look", "Serve", "Hang"])
	_station(0, -3.95, "Step up to the pulpit", ["Give", "Take"])
	stations[-1].stage = {"kind": "pulpit", "at": Transform3D(Basis(), SPOT + Vector3(0, 0, -3.95)), "cam": [SPOT + Vector3(1.3, 2.5, 0.1), SPOT + Vector3(-0.1, 2.45, -4.0)],
		"hall": [SPOT + Vector3(1.9, 3.3, -6.6), SPOT + Vector3(-0.4, 1.3, 2.4)]}

## Where the named members stand when they are home: place, which way they look, what they do, and the way out of the room.
const HOMES := [
	[-4.6, 1.6, -0.9, [[-3.4, 5.0], [0.0, 5.0]]], [3.9, 1.6, 0.9, [[3.4, 5.0], [0.0, 5.0]]], [-5.6, -1.6, 2.6, [[-3.4, -3.0], [0.0, -3.0]]],
	[10.6, -2.6, -2.2, [[3.4, -3.0], [0.0, -3.0]]], [-11.0, 6.0, 1.6, [[-3.4, 5.0], [0.0, 5.0]]], [10.6, 8.3, -2.3, [[3.4, 5.6], [0.0, 5.0]]],
	[-10.4, -2.4, 1.2, [[-3.4, -3.0], [0.0, -3.0]]], [-3.9, 8.7, -2.2, [[-3.4, 5.0], [0.0, 5.0]]], [4.0, -8.3, 0.6, [[3.4, -3.0], [0.0, -3.0]]],
	[10.7, 1.4, -0.8, [[10.6, 6.6], [3.4, 5.6], [0.0, 5.0]]],
]

## Behind the hall of The Last Order: a passage with a kitchen, the dispatch room, bunks and the room of the little Machine.
func _cloister() -> void:
	var red := _paint("7a201a", 0.35)
	var wood := _paint("5a3018", 0.4)
	var plaster := _paint("5c5348", 0.85)
	var gold := kit.worn(Color("c89a3a"), 0.28, 0.85, 0.1)
	var amber := kit.glow(Color("ffb050"), 2.2)
	var high := size.y
	var wall := func(x: float, z: float, w: float, d: float) -> void:
		_b(x, 0, z, w, high, d, plaster)
		_b(x, 0, z, w + 0.06, 0.95, d + 0.06, wood)
		_solid(x, z, w, d, high)
	# one doorway into every room
	for s in [[-1.0, "KITCHEN", "BUNKS"], [1.0, "DISPATCH", "THE LITTLE MACHINE"]]:
		var x: float = s[0] * 2.2
		wall.call(x, 8.25, 0.3, 3.5)
		wall.call(x, 1.0, 0.3, 5.0)
		wall.call(x, -7.25, 0.3, 5.5)
		for door in [[5.0, s[1]], [-3.0, s[2]]]:
			_b(x, 3.7, door[0], 0.3, high - 3.7, 3.0, plaster)
			for side in [-1.0, 1.0]:
				_b(x, 0, door[0] + side * 1.5, 0.42, 3.75, 0.14, gold)
			_b(x, 3.65, door[0], 0.42, 0.14, 3.1, gold)
			kit.text(door[1], 0.3 if door[1].length() < 10 else 0.2, amber, _at(x - s[0] * 0.18, 4.2, door[0], -s[0] * PI / 2))
		wall.call(s[0] * 7.18, 0.0, 9.64, 0.3)
	_rug(0, 0.5, 1.9, 16.5, "7a1c1c")
	for z in [5.0, -3.0]:
		kit.bar(Vector3(0, 4.0, z), Vector3(0, high, z), 0.015, kit.cable_mat)
		kit.put(M.sphere(0.34), kit.glow(Color("ff5a1c"), 0.9), _at(0, 3.8, z) * Transform3D(Basis.from_scale(Vector3(1, 0.85, 1)), Vector3.ZERO), Kit.GLOW)
		_lamp(0, 3.2, z, Color("ff9a50"), 1.3, 6.0)
	# at the end of the passage: the founder's apron in a frame
	var end := _wall(0)
	kit.box(Vector3(1.9, 2.5, 0.08), gold, end.translated_local(Vector3(0, 2.4, 0.06)), Kit.STRUCTURE)
	kit.box(Vector3(1.65, 2.25, 0.05), kit.dark, end.translated_local(Vector3(0, 2.4, 0.1)), Kit.STRUCTURE)
	kit.box(Vector3(0.9, 1.15, 0.04), kit.loose(kit.paper), end.translated_local(Vector3(0, 2.15, 0.14)), Kit.STRUCTURE)
	kit.box(Vector3(0.5, 0.55, 0.04), kit.loose(kit.paper), end.translated_local(Vector3(0, 2.95, 0.14)), Kit.STRUCTURE)
	kit.text("FORTY YEARS", 0.2, amber, end.translated_local(Vector3(0, 3.95, 0.1)))
	_cloister_kitchen(red, wood, gold)
	_cloister_dispatch(wood, gold, amber)
	_cloister_bunks(wood)
	_cloister_parts(red, gold, amber)
	# whoever is home
	var here: Array = Order.home(st.s) if st else []
	for id in here:
		_house(id)

func _cloister_kitchen(red: Dictionary, wood: Dictionary, gold: Dictionary) -> void:
	# the big pot on its fire
	kit.put(M.cylinder(1.15, 1.25, 0.75, 32), _paint("4a4440", 0.8), _at(-8.0, 0.375, 2.3), Kit.STRUCTURE)
	for k in 10:
		var a := TAU * k / 10.0
		kit.box(Vector3(0.24, 0.16, 0.04), kit.glow(Color("ff6a1c"), 3.0), _at(-8.0 + sin(a) * 1.21, 0.3, 2.3 + cos(a) * 1.21, a), Kit.GLOW)
	kit.put(M.cylinder(1.05, 0.85, 0.95, 32), gold, _at(-8.0, 1.2, 2.3), Kit.STRUCTURE)
	kit.put(M.torus(0.98, 1.1), gold, _at(-8.0, 1.68, 2.3), Kit.STRUCTURE)
	kit.put(M.cylinder(0.96, 0.96, 0.03, 32), kit.glow(Color("d8762a"), 0.5), _at(-8.0, 1.69, 2.3), Kit.STRUCTURE)
	for k in 9: # what floats in it
		var a := _rng.randf() * TAU
		var q := sqrt(_rng.randf()) * 0.75
		kit.put(M.cylinder(0.09, 0.09, 0.03, 12), _paint(["e8d8b0", "6a9a4a", "d85a3a"][k % 3], 0.5), _at(-8.0 + sin(a) * q, 1.715, 2.3 + cos(a) * q), Kit.STRUCTURE)
	kit.steam(Vector3(-8.0, 1.7, 2.3), 2.6)
	_solid(-8.0, 2.3, 2.1, 2.1, 1.7)
	_pendant(-8.0, 3.7, 3.0, Color("ffc080"), 2.0, 8.0)
	_station(-8.0, 4.3, "Step up to the big pot", ["pot"])
	stations[-1].stage = {"kind": "solo", "look": SPOT + Vector3(-8.0, 0, 2.3), "stand": SPOT + Vector3(-8.0, 0, 4.0), "pot": SPOT + Vector3(-8.0, 1.75, 2.3)}
	# shelves along the wall, and a long table with bowls
	_shelf(-11.5, 1.9, PI / 2, 2.6, 3.0, 1)
	_b(-7.8, 1.22, 7.9, 5.0, 0.1, 1.3, wood)
	for s in [-1.0, 1.0]:
		_b(-7.8 + s * 2.1, 0, 7.9, 0.16, 1.22, 1.0, kit.dark)
	_solid(-7.8, 7.9, 5.0, 1.4, 1.4)
	for k in 5:
		kit.put(M.cylinder(0.2, 0.11, 0.15, 20), _paint("b8322a", 0.25), _at(-9.8 + k * 1.0, 1.345, 7.7 + 0.4 * (k % 2)), Kit.STRUCTURE)
		if k % 2 == 0:
			_paper_hat(Vector3(-9.35 + k * 1.0, 1.28, 8.15))
	for k in 4:
		_stool(-9.6 + k * 1.2, 9.1, red)
	_solid(-7.8, 9.1, 4.4, 0.7, 1.1)
	_lamp(-7.8, 3.6, 7.4, Color("ffb070"), 1.2, 6.0)
	kit.text("NOBODY LEAVES HUNGRY", 0.24, kit.glow(Color("ffb050"), 1.8), _wall(2).translated_local(Vector3(7.6, 3.6, 0.1)))

func _paper_hat(p: Vector3) -> void:
	for s in [-1.0, 1.0]:
		kit.box(Vector3(0.34, 0.24, 0.015), kit.loose(kit.paper), Transform3D(Basis(Vector3.RIGHT, s * 0.45), p + Vector3(0, 0.12, s * 0.05)))

func _cloister_dispatch(wood: Dictionary, gold: Dictionary, amber: Dictionary) -> void:
	# the city on a table, every district in its own colour
	_b(7.2, 0.95, 4.0, 3.6, 0.28, 2.5, wood)
	_b(7.2, 1.23, 4.0, 3.4, 0.03, 2.3, kit.dark)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_b(7.2 + sx * 1.5, 0, 4.0 + sz * 1.0, 0.18, 0.95, 0.18, gold)
	for i in range(-4, 5):
		for j in range(-4, 5):
			var hue := Color(Districts.LIST[Districts.letter(i, j)].c)
			for k in 2:
				var tall := _rng.randf_range(0.06, 0.2) + (0.22 if absi(i) + absi(j) < 2 else 0.0)
				kit.box(Vector3(0.13, tall, 0.17), kit.glow(hue, 0.35 + 0.5 * k), _at(7.2 + i * 0.36 + (k - 0.5) * 0.15, 1.26 + tall * 0.5, 4.0 + j * 0.245), Kit.GLOW)
	kit.put(M.cylinder(0.05, 0.05, 0.4, 12), amber, _at(7.2 - 3 * 0.36, 1.6, 4.0 - 2 * 0.245), Kit.GLOW) # here we are
	_solid(7.2, 4.0, 3.6, 2.5, 1.4)
	_pendant(7.2, 3.6, 4.3, Color("ffd8a0"), 2.2, 8.0)
	_station(7.2, 6.3, "Look at the errands", ["board"])
	stations[-1].stage = {"kind": "solo", "look": SPOT + Vector3(7.2, 0, 4.0), "stand": SPOT + Vector3(7.2, 0, 6.1)}
	# order slips on a rail along the wall
	var f := _wall(3).translated_local(Vector3(5.0, 0, 0))
	for y in [3.3, 2.35]:
		kit.box(Vector3(6.4, 0.09, 0.12), kit.steel, f.translated_local(Vector3(0, y, 0.14)), Kit.STRUCTURE)
		for k in 13:
			if _rng.randf() < 0.8:
				var long := _rng.randf_range(0.45, 0.75)
				kit.box(Vector3(0.34, long, 0.02), kit.loose(kit.paper), f.translated_local(Vector3(-2.95 + k * 0.49, y - long * 0.5, 0.2)))
				kit.box(Vector3(0.22, 0.03, 0.01), kit.dark, f.translated_local(Vector3(-2.95 + k * 0.49, y - 0.2, 0.215)))
	kit.text("ORDERS", 0.34, amber, f.translated_local(Vector3(0, 3.8, 0.1)))
	_shelf(6.6, 9.45, PI, 3.4, 2.2, 2)
	for s in 3:
		_paper_hat(Vector3(5.6 + s * 0.9, 2.2, 9.35))

func _cloister_bunks(wood: Dictionary) -> void:
	for k in 3:
		var x := -10.4 + k * 3.2
		if k == 1:
			_bed_on(_at(x, 0, -7.75), 2.3)
			_solid(x, -7.75, 2.45, MATTRESS + 0.2, 1.0)
		else:
			_bed(x, -7.75, 0.0, 2.3, _paint(["7a4a20", "", "2a5a58"][k], 0.95))
		_b(x, 0, -9.85, 2.5, 1.7, 0.16, wood)
		kit.box(Vector3(0.9, 0.05, 0.04), kit.glow(Color("ffc070"), 2.0), _at(x, 1.85, -9.8), Kit.GLOW)
	_station(-7.2, -4.7, "Lie down on your bunk", ["bunks"])
	stations[-1].stage = _sleeper(_at(-7.2, 0, -7.75), 0.9, 2.3, "7a2a20", [Vector3(2.5, 2.9, 3.6), Vector3(0.2, 1.1, -0.3)])
	_lamp(-7.0, 3.6, -4.2, Color("ffb478"), 1.7, 8.0)
	kit.put(M.sphere(0.4), kit.glow(Color("ffd8a0"), 1.1), _at(-7.0, 4.0, -4.2), Kit.GLOW)
	kit.bar(Vector3(-7.0, 4.3, -4.2), Vector3(-7.0, size.y, -4.2), 0.015, kit.cable_mat)
	for k in 4: # lockers
		_b(-9.3 + k * 1.0, 0, -0.55, 0.94, 2.7, 0.7, _paint(["6a4a2a", "7a2a20"][k % 2], 0.5))
		kit.box(Vector3(0.05, 0.3, 0.05), kit.steel, _at(-9.0 + k * 1.0, 1.5, -0.93))
	_solid(-7.8, -0.55, 4.0, 0.7, 2.7)

func _cloister_parts(red: Dictionary, gold: Dictionary, amber: Dictionary) -> void:
	_b(7.2, 0, -8.7, 4.2, 0.4, 2.2, red)
	kit.box(Vector3(4.2, 0.05, 0.05), amber, _at(7.2, 0.36, -7.58), Kit.GLOW)
	kit.put(M.rounded_box(1.9, 1.25, 1.0, 0.1, 0.05), _paint("5a3018", 0.4), _at(7.2, 0.4, -8.7), Kit.STRUCTURE)
	_solid(7.2, -8.7, 4.2, 2.2, 3.0)
	for n in 2:
		kit.put(M.torus(1.05 + n * 0.3, 1.11 + n * 0.3), amber, _at(7.2, 3.0, -9.8) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Kit.GLOW)
	# what is left of her: a frame, a head and one eye
	var o := Vector3(7.2, 1.65, -8.7)
	kit.bar(o + Vector3(0, 0, -0.1), o + Vector3(0, 1.3, -0.1), 0.07, kit.steel, Kit.STRUCTURE, 10)
	kit.bar(o + Vector3(-0.6, 0.85, -0.1), o + Vector3(0.6, 0.85, -0.1), 0.05, kit.steel, Kit.STRUCTURE, 10)
	kit.put(M.rounded_box(0.72, 0.56, 0.55, 0.16, 0.1), gold, _at(o.x, o.y + 1.12, o.z), Kit.STRUCTURE)
	kit.box(Vector3(0.52, 0.2, 0.04), kit.plastic, _at(o.x, o.y + 1.42, o.z + 0.27), Kit.STRUCTURE)
	kit.put(M.sphere(0.06), kit.glow(Color("ffa040"), 4.5), _at(o.x + 0.13, o.y + 1.42, o.z + 0.3), Kit.GLOW)
	kit.bar(o + Vector3(-0.5, 0.85, -0.1), o + Vector3(-0.55, 0.35, 0.2), 0.08, gold, Kit.STRUCTURE, 10)
	_sister_mesh("eye", M.sphere(0.06), o + Vector3(-0.13, 1.42, 0.3))
	_sister_mesh("chest", M.rounded_box(0.95, 0.8, 0.3, 0.12, 0.08), o + Vector3(0, 0.15, 0.08))
	_sister_mesh("heart", M.sphere(0.13), o + Vector3(0, 0.6, 0.27))
	_sister_mesh("arm", M.sphere(0.13), o + Vector3(0.55, 0.85, -0.05))
	_sister_mesh("arm", M.cylinder(0.07, 0.08, 0.55, 14), o + Vector3(0.6, 0.62, 0.15), Basis(Vector3.RIGHT, -0.75))
	_sister_mesh("arm", M.cylinder(0.16, 0.09, 0.12, 18), o + Vector3(0.6, 0.45, 0.42))
	_sister_mesh("pot", M.cylinder(0.32, 0.22, 0.3, 24), o + Vector3(-0.42, 0.16, 0.42))
	_sister_mesh("bell", M.sphere(0.15), o + Vector3(0, 1.82, 0.0), Basis.from_scale(Vector3(1, 0.7, 1)))
	_sister_mesh("bell", M.cylinder(0.02, 0.02, 0.1, 8), o + Vector3(0, 1.93, 0.0))
	for p in Order.PARTS:
		_dress_part(p, st != null and p in Order.parts(st.s))
	_station(7.2, -6.4, "Look at the little Machine", ["parts"])
	stations[-1].stage = {"kind": "solo", "look": SPOT + Vector3(7.2, 0, -8.7), "stand": SPOT + Vector3(7.2, 0, -6.2)}
	_lamp(7.2, 3.8, -6.6, Color("ffd090"), 2.0, 7.5)
	_rug(7.2, -5.2, 2.4, 3.6, "7a1c1c")
	for k in 14: # candles
		var h := _rng.randf_range(0.14, 0.4)
		var x := 7.2 + (1.0 if k % 2 else -1.0) * _rng.randf_range(1.2, 1.95)
		var z := _rng.randf_range(-8.9, -7.8)
		kit.put(M.cylinder(0.05, 0.05, h, 8), _paint("d8c8a8", 0.6), _at(x, 0.4 + h * 0.5, z), Kit.STRUCTURE)
		kit.put(M.sphere(0.035), kit.glow(Color("ffb040"), 7), _at(x, 0.45 + h, z), Kit.GLOW)
	for k in 6: # slips on strings
		for y in 2:
			kit.box(Vector3(0.28, 0.5, 0.02), kit.loose(kit.paper), _wall(3).translated_local(Vector3(-7.6 + k * 0.75, 3.8 - y * 0.8, 0.12 + 0.02 * (k % 2))))

func _sister_mesh(part: String, mesh: Mesh, at: Vector3, turn := Basis()) -> void:
	var mi := M.add(self, mesh, null, at)
	mi.basis = turn
	_sister.get_or_add(part, []).append(mi)

## A part that was found is gold, or glows; one that is missing is a hint of where it goes.
func _dress_part(part: String, found: bool) -> void:
	var skin: Material
	if not found:
		var ghost := StandardMaterial3D.new()
		ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ghost.albedo_color = Color(1.0, 0.7, 0.35, 0.13)
		skin = ghost
	elif part in ["eye", "heart"]:
		skin = M.neon(Color("ffa040") if part == "eye" else Color("ff5a2a"), 4.0)
	else:
		skin = M.pbr(Color("d8a840"), 0.25, 0.85)
	for mi in _sister[part]:
		mi.material_override = skin

func add_part(part: String) -> void:
	if _sister.has(part):
		_dress_part(part, true)

## Gives a member a free place to stand. With `walks` they come in through the door.
func _house(id: String, walks := false) -> void:
	var taken := _people.filter(func(p): return p.has("member")).map(func(p): return p.spot)
	var k := 0
	while k in taken:
		k += 1
	if k >= HOMES.size():
		return
	var h: Array = HOMES[k]
	var p: Dictionary = Order.PEOPLE[id]
	_person(p.model, h[0], h[1], h[2], Color(p.j), false, p.does if p.does != "Look around" else "")
	var one: Dictionary = _people[-1]
	one.merge({"member": id, "spot": k})
	if walks:
		solids.erase(one.space)
		one.erase("space")
		var way: Array = h[3].map(func(q): return Vector3(q[0], 0, q[1]))
		way.reverse()
		way.append(one.home)
		one.node.position = way_out
		one.node.act("")
		one.merge({"path": way, "leaves": false})

## Members who go out: they walk through the passage to the door and are gone.
func see_off(who: Array) -> void:
	for one in _people:
		if one.get("member", "") in who and not one.get("leaves", false):
			if one.has("space"):
				solids.erase(one.space)
				one.erase("space")
			var way: Array = HOMES[one.spot][3].map(func(q): return Vector3(q[0], 0, q[1]))
			way.append(way_out)
			one.node.act("")
			one.node.watch(null)
			one.node.face(null)
			one.merge({"path": way, "leaves": true}, true)

## Whoever has come home while the player is here walks in.
func _let_in() -> void:
	if st == null:
		return
	var here := _people.map(func(p): return p.get("member", ""))
	for id in Order.home(st.s):
		if not id in here:
			_house(id, true)

## The member next to somebody, or an empty dictionary.
func member_at(at: Vector3) -> Dictionary:
	var best := {}
	var closest := 2.6
	for p in _people:
		if p.has("member") and not p.has("path"):
			var d: float = p.node.global_position.distance_to(at)
			if d < closest:
				closest = d
				best = p
	return best

## The Loaded Die: a cellar with four ways to lose money, and one lamp over each of them.
func _bones() -> void:
	var felt := _paint("1c5a40", 0.95)
	var wood := _paint("4a2c1a", 0.4)
	var red := _paint("6a1c22", 0.85)
	# twenty-one, on half a moon of felt
	var t := _at(-4.6, 0, -3.4)
	kit.put(M.cylinder(1.75, 1.75, 0.16, 40), wood, t.translated_local(Vector3(0, 1.3, 0)), Kit.STRUCTURE)
	kit.put(M.cylinder(1.58, 1.58, 0.02, 40), felt, t.translated_local(Vector3(0, 1.39, 0)), Kit.STRUCTURE)
	kit.put(M.cylinder(0.3, 0.6, 1.25, 20), kit.dark, t.translated_local(Vector3(0, 0.62, 0)), Kit.STRUCTURE)
	_solid(-4.6, -3.4, 3.2, 3.2, 1.4)
	_person("crowd_c", -4.6, -5.8, 0.0, Color("241c28"))
	_gamble("cards", Tables.Felt, t, 1)
	_pendant(-4.6, 3.3, -3.4, Color("ffd8a0"), 1.15, 6.0)
	_station(-4.6, -1.0, "Play twenty-one", ["Twenty-one"])
	stations[-1].stage = {"kind": "table", "table": "cards"}
	# liar's dice, with the twins
	t = _at(4.8, 0, -3.6)
	kit.put(M.cylinder(1.2, 1.2, 0.12, 8), wood, t.translated_local(Vector3(0, 1.3, 0)), Kit.STRUCTURE)
	kit.put(M.cylinder(1.05, 1.05, 0.02, 8), red, t.translated_local(Vector3(0, 1.37, 0)), Kit.STRUCTURE)
	kit.bar(Vector3(4.8, 0, -3.6), Vector3(4.8, 1.25, -3.6), 0.16, kit.dark, Kit.STRUCTURE, 10)
	_solid(4.8, -3.6, 2.2, 2.2, 1.4)
	for s in [-1.0, 1.0]:
		_person("crowd_g", 4.8 + s * 0.8, -5.6, -s * 0.12, Color("5a1a2a"))
	_gamble("liar", Tables.Dice, t, 2)
	_pendant(4.8, 3.3, -3.6, Color("ffb070"), 1.1, 5.5)
	_station(4.8, -1.4, "Play liar's dice", ["Liar"])
	stations[-1].stage = {"kind": "table", "table": "liar"}
	# three cups on a crate
	_crate(-5.6, 2.2, 1.35)
	_person(_anyone(), -7.0, 2.2, PI / 2, Color("6e6a28"))
	_gamble("cups", Tables.Shells, _at(-5.6, 0, 2.2, PI / 2), 1)
	_pendant(-5.6, 3.2, 2.2, Color("ffe0b0"), 0.85, 5.0)
	_station(-3.7, 2.2, "Watch the cups", ["Three cups"])
	stations[-1].stage = {"kind": "table", "table": "cups"}
	# the rats, in a ring of old boards
	var mid := Vector3(4.6, 0, 3.0)
	kit.put(M.cylinder(1.9, 1.9, 0.5, 36), _paint("5a4a34", 0.95), Transform3D(Basis.from_scale(Vector3(1.25, 1, 0.8)), mid + Vector3(0, 0.45, 0)), Kit.STRUCTURE)
	kit.put(M.cylinder(0.95, 1.0, 0.36, 28), _paint("4a2c1a", 0.7), Transform3D(Basis.from_scale(Vector3(1.3, 1, 0.62)), mid + Vector3(0, 0.82, 0)), Kit.STRUCTURE)
	for k in 28:
		var a := TAU * k / 28.0
		var at := mid + Vector3(cos(a) * 2.42, 0.5, sin(a) * 1.56)
		kit.box(Vector3(0.08, 1.0, 0.46), wood if k % 3 else kit.rusty, Transform3D(Basis(Vector3.UP, -atan2(sin(a) * 2.42, cos(a) * 1.56)), at), Kit.STRUCTURE)
	_gamble("rats", Tables.Ring, _at(mid.x, 0, mid.z), 0)
	kit.box(Vector3(0.05, 0.02, 0.86), kit.glow(Color("f0ebdf"), 1.0), _at(mid.x, 0.712, mid.z + 1.14), Kit.LITTER)
	_solid(mid.x, mid.z, 4.9, 3.2, 1.0)
	_person("crowd_h", mid.x + 0.5, mid.z - 2.2, 0.0, Color("383c50"))
	_person(_anyone(), mid.x - 1.0, mid.z - 2.2, 0.1, _coat())
	_pendant(4.6, 3.2, 3.0, Color("ffc890"), 1.05, 5.5)
	_station(1.4, 3.2, "Bet on the rats", ["Bet on"])
	stations[-1].stage = {"kind": "table", "table": "rats"}
	var board := _wall(3).translated_local(Vector3(3.0, 2.7, 0.06)) # today's odds in chalk
	kit.box(Vector3(2.8, 1.7, 0.08), _paint("1a221e", 0.95), board, Kit.STRUCTURE)
	for k in 5:
		kit.text(["COLONEL  2.5", "FUSE  3.6", "BEANS  5", "STATIC  7", "GRAVY  11"][k], 0.2, _paint("d8d8c8", 1.0), board.translated_local(Vector3(0, 0.6 - k * 0.3, 0.05)), Kit.STRUCTURE, 0.01)
	# whoever counts the money, behind a grille
	_counter(0, -5.6, 3.0, kit.steel, kit.rusty)
	for k in 9:
		kit.bar(Vector3(-1.3 + k * 0.325, 1.65, -5.6), Vector3(-1.3 + k * 0.325, 3.3, -5.6), 0.025, kit.steel)
	kit.box(Vector3(3.0, 0.1, 0.12), kit.steel, _at(0, 3.3, -5.6), Kit.STRUCTURE)
	kit.text("CASH ONLY", 0.3, kit.glow(accent, 2.2), _at(0, 3.62, -5.55))
	for k in 5:
		kit.put(M.rounded_box(0.34, 0.1 + 0.05 * (k % 3), 0.18, 0.02, 0.01), _paint("6a8a60", 0.9), _at(-0.9 + k * 0.42, 1.65, -5.75), Kit.LITTER)
	_bench(-7.3, -1.2, PI / 2, 2.4, red)
	_crate(6.9, -0.2, 0.9)
	_crate(7.0, -0.2, 0.7, 0.9)
	kit.barrels(-6.9, 5.3, 2)
	kit.boxes(6.6, 5.6, 3)
	_pipes(-6.5)
	_sign(1, 1.6, 3.3, "NO LUCK, NO REFUND", 0.3, Color("ffb050"))
	kit.graffiti(_wall(1).translated_local(Vector3(-4.6, 1.4, 0)))
	kit.posters(_wall(2).translated_local(Vector3(4.6, 0.3, 0)))
	for x in [-4.6, 4.8]: # nobody has opened a window in here, because there is none
		kit.steam(Vector3(x, 2.6, -3.5), 1.6)

func _gamble(key: String, type: GDScript, at: Transform3D, crew: int) -> void:
	tables[key] = {"type": type, "at": at, "crew": _people.slice(_people.size() - crew), "node": null}
	fresh_table(key)

## Clears a table and sets it up again as it was. Whatever still moved there stops with it.
func fresh_table(key: String) -> Node3D:
	var t: Dictionary = tables[key]
	if t.node:
		remove_child(t.node)
		t.node.queue_free()
	t.node = t.type.new()
	t.node.set_meta("font", kit.font)
	t.node.crew = t.crew.map(func(p): return p.node)
	t.node.transform = t.at
	add_child(t.node)
	return t.node

## The player steps up, and the people behind the table turn to the game.
func join_table(key: String, main) -> Node3D:
	for p in tables[key].crew:
		p.dealing = true
	var node := fresh_table(key)
	node.open(main)
	return node

## The game is over and the people behind the table go back to waiting.
func close_table(key: String) -> void:
	tables[key].node.shut()
	fresh_table(key)
	for p in tables[key].crew:
		p.erase("dealing")
		p.met = false

# ---------- businesses to own (business.gd) ----------
const BUY := ["Buy the place", "Go through"]
## Makes something that stands upright face the room.
const FLAT := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))

## A board beside the way in, gone once the place is sold.
func _for_sale() -> void:
	var f := _wall(2).translated_local(Vector3(3.4, 2.5, 0.1))
	kit.box(Vector3(2.5, 1.3, 0.08), kit.dark, f, Kit.STRUCTURE)
	kit.text("FOR SALE", 0.42, kit.glow(Color("ffd84a"), 2.2), f.translated_local(Vector3(0, 0.22, 0.07)))
	kit.text(Business.money(Business.LIST[kind].price) + " ¢", 0.3, kit.glow(Color("f4f0e4"), 1.6), f.translated_local(Vector3(0, -0.3, 0.07)))

func _ball(at: Vector3, r: Vector3, skin, group := Kit.STRUCTURE) -> void:
	kit.put(M.sphere(1.0), skin, Transform3D(Basis.from_scale(r), at), group)

## A disc or a ring on edge, facing the room.
func _disc(mesh: Mesh, at: Vector3, skin, group := Kit.GLOW) -> void:
	kit.put(mesh, skin, Transform3D(FLAT, at), group)

func _radio() -> void:
	var foam := _paint("241f3a", 0.95)
	var red := kit.glow(Color("ff3048"), 2.6)
	# the studio: a corner padded with foam, and the desk where the city listens
	for i in 14:
		for j in 5:
			if (i + j) % 2 == 0:
				kit.box(Vector3(0.6, 0.6, 0.16), foam, _at(-6.9 + i * 0.62, 1.1 + j * 0.62, -6.38), Kit.STRUCTURE)
	_rug(-3.0, -3.6, 7.0, 4.6, "3c3468")
	kit.put(M.cylinder(1.5, 1.5, 0.12, 36), _paint("5a3c28", 0.35), _at(-3.0, 1.3, -3.7), Kit.STRUCTURE)
	kit.put(M.cylinder(0.9, 1.0, 1.24, 28), _paint("1c1a2c", 0.5), _at(-3.0, 0.62, -3.7), Kit.STRUCTURE)
	kit.put(M.torus(0.96, 1.02), kit.glow(accent, 2.4), _at(-3.0, 1.1, -3.7), Kit.GLOW)
	_solid(-3.0, -3.7, 2.8, 2.6, 1.4)
	for s in [-1.0, 1.0]: # two microphones on arms
		var foot := Vector3(-3.0 + s * 1.15, 1.36, -3.7)
		var tip := Vector3(-3.0 + s * 0.35, 1.95, -3.7 + s * 0.45)
		kit.bar(foot, foot + Vector3(s * 0.15, 0.95, 0), 0.03, kit.steel, Kit.STRUCTURE)
		kit.bar(foot + Vector3(s * 0.15, 0.95, 0), tip + Vector3(0, 0.22, 0), 0.03, kit.steel, Kit.STRUCTURE)
		kit.put(M.capsule(0.1, 0.34), kit.dark, _at(tip.x, tip.y, tip.z), Kit.STRUCTURE)
		kit.put(M.torus(0.1, 0.125), red, _at(tip.x, tip.y, tip.z), Kit.GLOW)
	kit.box(Vector3(0.7, 0.45, 0.04), kit.glow(accent, 0.9), _at(-3.6, 1.62, -4.4, 0.4), Kit.GLOW)
	_person("crowd_a", -3.0, -5.45, 0.0, Color("8e3a6c"))
	kit.box(Vector3(2.4, 0.75, 0.16), kit.dark, _at(-3.0, 4.35, -6.3), Kit.STRUCTURE)
	kit.text("ON AIR", 0.5, red, _at(-3.0, 4.35, -6.2))
	_lamp(-3.0, 3.6, -2.9, Color("ffd8c0"), 1.6, 6.5)
	_station(-3.0, -1.75, "Sit in on the show", ["Say a few"])
	# the mixing desk under the levels of the song that is on
	var desk := _at(-6.4, 0, 1.8, PI / 2)
	kit.box(Vector3(4.6, 1.2, 1.0), kit.dark, desk.translated_local(Vector3(0, 0.6, 0)), Kit.STRUCTURE)
	kit.box(Vector3(4.6, 0.08, 1.1), kit.steel, desk * Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, 1.32, 0)), Kit.STRUCTURE)
	for k in 14:
		for row in 3:
			kit.box(Vector3(0.1, 0.06, 0.1), kit.glow([accent, Color("35f2e0"), Color("ff5aa8")][(k + row) % 3], 1.8) if (k * 5 + row * 3) % 4 else kit.dark, desk * Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(-2.05 + k * 0.315, 1.4, -0.3 + row * 0.28)), Kit.GLOW)
	_solid_at(desk, 4.6, 1.1, 1.5)
	for k in 16:
		var high := 0.35 + 1.5 * absf(sin(k * 0.9)) * absf(cos(k * 0.37))
		kit.box(Vector3(0.2, high, 0.05), kit.glow(accent.lerp(Color("35f2e0"), k / 16.0), 2.0), _wall(1).translated_local(Vector3(-4.0 + k * 0.28, 2.1 + high * 0.5, 0.06)), Kit.GLOW)
	# the front desk, and forty years of records behind it
	_counter(4.2, -2.6, 4.2, _paint("5a3c28", 0.35), _paint("2c2848"))
	_till(5.4, -2.6)
	_person("crowd_c", 4.0, -4.1, 0.0, Color("383c50"))
	_station(4.0, -0.9, "Talk to the station manager", BUY)
	_shelf(4.4, -5.9, 0, 5.4, 3.5, 0)
	_sign(0, 4.4, 4.4, "NOVA FM", 0.62, accent)
	_bench(6.5, 2.4, -PI / 2, 3.2, _paint("5a3a7a", 0.8))
	_table(4.6, 2.4, 0.6)
	_plant(6.6, 5.2)
	for k in 3: # the records that made them famous
		var f := _wall(3).translated_local(Vector3(-3.4 + k * 1.3, 3.2, 0.06)) * Transform3D(FLAT, Vector3.ZERO)
		kit.put(M.cylinder(0.52, 0.52, 0.05, 28), kit.worn(Color("c89a3a"), 0.25, 0.85, 0.0), f, Kit.STRUCTURE)
		kit.put(M.cylinder(0.17, 0.17, 0.02, 20), _paint(["a83a5a", "3a7a8a", "6a4a9a"][k]), f.translated_local(Vector3(0, 0.035, 0)), Kit.STRUCTURE)
	_lamp(4.2, 4.0, 0.6, Color("ffe0c0"), 1.8, 9.0)
	_lamp(-4.6, 4.0, 3.0, accent, 1.6, 8.0)

func _casino() -> void:
	var gold := kit.worn(Color("c89a3a"), 0.26, 0.85, 0.0)
	var lamp := kit.glow(Color("ffd890"), 3.4)
	var spots := []
	var paper := SubViewport.new()
	paper.size = Vector2i(256, 2048)
	paper.disable_3d = true
	paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(paper)
	var ink := Tables.Strip.new()
	ink.font = kit.font
	ink.size = Vector2(256, 2048)
	paper.add_child(ink)
	_strip = paper.get_texture()
	for k in 5:
		spots.append([-8.1, -4.6 + k * 1.85, PI / 2])
	for k in 4:
		spots.append([-5.4 + k * 1.75, -6.1, 0.0])
	for s in spots.size(): # one-armed bandits
		var f := _at(spots[s][0], 0, spots[s][1], spots[s][2])
		kit.put(M.rounded_box(1.35, 1.35, 1.1, 0.12, 0.06), _paint("7a1422", 0.3), f, Kit.STRUCTURE)
		kit.put(M.rounded_box(1.35, 1.55, 0.85, 0.3, 0.08), gold, f.translated_local(Vector3(0, 1.35, -0.1)), Kit.STRUCTURE)
		kit.box(Vector3(1.2, 0.07, 0.4), kit.steel, f.translated_local(Vector3(0, 1.42, 0.55)), Kit.STRUCTURE)
		kit.box(Vector3(1.2, 0.09, 0.03), kit.steel, f.translated_local(Vector3(0, 1.49, 0.75)), Kit.STRUCTURE)
		var one := Tables.Slot.new()
		add_child(one)
		one.transform = f
		one.build(_strip, accent)
		slots.append(one)
		_solid_at(f, 1.4, 1.2, 3.0)
	for k in 4: # those along the back wall are free
		var x: float = spots[5 + k][0]
		_station(x, -4.3, "Try your luck", ["Pull the lever"])
		stations[-1].stage = {"kind": "solo", "look": SPOT + Vector3(x, 0, -6.1), "stand": SPOT + Vector3(x + 0.45, 0, -4.88), "slot": 5 + k}
	# roulette
	var mid := Vector3(-1.6, 0, 0.4)
	kit.put(M.rounded_box(5.4, 0.24, 2.7, 0.9, 0.06), _paint("5a2c1c", 0.3), _at(mid.x, 1.18, mid.z), Kit.STRUCTURE)
	kit.put(M.rounded_box(5.0, 0.03, 2.3, 0.75, 0.01), _paint("12603a", 0.95), _at(mid.x, 1.42, mid.z), Kit.STRUCTURE)
	for s in [-1.6, 1.6]:
		kit.put(M.cylinder(0.45, 0.6, 1.18, 20), _paint("5a2c1c", 0.3), _at(mid.x + s, 0.59, mid.z), Kit.STRUCTURE)
	_solid(mid.x, mid.z, 5.4, 2.7, 1.5)
	for i in 8:
		for j in 3:
			kit.box(Vector3(0.28, 0.012, 0.42), kit.glow(Color("c81830") if (i + j) % 2 else Color("100c10"), 0.25), _at(mid.x - 0.55 + i * 0.32, 1.456, mid.z - 0.5 + j * 0.46), Kit.LITTER)
	for c in [[0.2, -0.4, 5], [0.9, 0.3, 3], [1.5, -0.1, 7], [-0.3, 0.55, 2]]:
		for n in c[2]:
			kit.put(M.cylinder(0.09, 0.09, 0.03, 14), _paint(["d02034", "efe8d8", "2060c0"][(n + c[2]) % 3], 0.4), _at(mid.x + c[0], 1.48 + n * 0.032, mid.z + c[1]), Kit.LITTER)
	kit.put(M.cylinder(0.98, 0.9, 0.16, 36), gold, _at(mid.x - 1.65, 1.5, mid.z), Kit.STRUCTURE)
	var wheel := Node3D.new()
	add_child(wheel)
	wheel.position = Vector3(mid.x - 1.65, 1.6, mid.z)
	for k in 18:
		var a := TAU * k / 18.0
		var slot := M.add(wheel, M.rounded_box(0.24, 0.03, 0.3, 0.02, 0.005), M.pbr(Color("c01828") if k % 2 else Color("141014"), 0.4), Vector3(sin(a) * 0.72, 0.0, cos(a) * 0.72), false)
		slot.rotation.y = a
	M.add(wheel, M.cylinder(0.08, 0.5, 0.2), M.pbr(Color("c89a3a"), 0.25, 0.85), Vector3(0, 0.05, 0), false)
	M.add(wheel, M.sphere(0.05), M.neon(Color.WHITE, 1.6), Vector3(0.52, 0.06, 0), false)
	_spin.append({"node": wheel, "speed": 1.7})
	_person("crowd_b", mid.x, mid.z - 2.1, 0.0, Color("7a1a24"))
	_person(_anyone(), mid.x + 1.2, mid.z + 2.0, PI, _coat())
	_person(_anyone(), -6.75, -2.98, -PI / 2, _coat())
	_regular = {"slot": slots[1], "who": _people[-1], "wait": 2.5}
	# the cage
	_counter(6.4, -3.4, 4.4, gold, _paint("5a1420"))
	for k in 7:
		kit.bar(Vector3(4.4 + k * 0.67, 1.65, -3.6), Vector3(4.4 + k * 0.67, 3.7, -3.6), 0.03, gold, Kit.STRUCTURE)
	_b(6.4, 3.7, -3.6, 4.4, 0.7, 0.4, _paint("5a1420", 0.3))
	kit.text("CASHIER", 0.42, kit.glow(accent, 2.4), _at(6.4, 4.05, -3.38))
	_person("crowd_c", 6.2, -5.0, 0.0, Color("30343c"))
	_station(6.2, -1.7, "Talk to the floor manager", BUY)
	_b(8.0, 0, -6.1, 1.3, 2.1, 1.2, kit.steel) # the safe
	kit.put(M.torus(0.22, 0.3), kit.dark, Transform3D(FLAT, Vector3(8.0, 1.2, -5.47)), Kit.STRUCTURE)
	_solid(8.0, -6.1, 1.3, 1.2, 2.1)
	_bench(8.1, 2.4, -PI / 2, 3.4, _paint("8a1c30", 0.8))
	_table(6.3, 2.4, 0.6)
	_sign(3, 2.0, 3.8, "LUCKY SEVENS", 0.55, accent)
	for x in [-5.0, 0.0, 5.0]: # chandeliers
		for n in 2:
			kit.put(M.torus(0.5 + n * 0.35, 0.56 + n * 0.35), gold, _at(x, 4.6 - n * 0.3, 0.6), Kit.STRUCTURE)
			for k in 8 + n * 4:
				var a := TAU * k / (8.0 + n * 4.0)
				kit.put(M.sphere(0.055), lamp, _at(x + cos(a) * (0.53 + n * 0.35), 4.52 - n * 0.3, 0.6 + sin(a) * (0.53 + n * 0.35)), Kit.GLOW)
		kit.bar(Vector3(x, 4.6, 0.6), Vector3(x, size.y, 0.6), 0.03, gold)
		_lamp(x, 3.8, 0.6, Color("ffcf90"), 2.0, 9.0)
	_lamp(-2.0, 3.6, -4.4, Color("ff9070"), 1.2, 6.0)

## Somebody has been at the same machine since Tuesday.
func _play_on(dt: float) -> void:
	_regular.wait -= dt
	if _regular.wait > 0.0:
		return
	_regular.wait = randf_range(8.0, 13.0)
	var who: Node3D = _regular.who.node
	var slot: Node3D = _regular.slot
	if _regular.who.met or slot.party > 0.0: # not while the player is looking
		return
	slot.clear()
	await slot.pull(who)
	await slot.pause(slot.spin(Tables.Slot.faces(randf() < 1.0 / 7.0)) + 0.3)
	if slot.is_winner():
		slot.jackpot(12)

func _water() -> void:
	var clean := Color("5ac8ff")
	for k in 4: # one tank for every stage: from brown to clear
		var x := -6.0 + k * 3.0
		var c := Color("7a5a2c").lerp(clean, k / 3.0)
		kit.put(M.cylinder(1.12, 1.2, 0.6, 28), kit.steel, _at(x, 0.3, -4.7), Kit.STRUCTURE)
		kit.put(M.cylinder(0.98, 0.98, 3.0, 28), kit.glow(c, 0.7 + 0.25 * k), _at(x, 2.1, -4.7), Kit.GLOW)
		kit.put(M.cylinder(0.3, 1.12, 0.7, 28), kit.steel, _at(x, 3.95, -4.7), Kit.STRUCTURE)
		for y in [0.95, 2.1, 3.3]:
			kit.put(M.torus(0.97, 1.07), kit.steel, _at(x, y, -4.7), Kit.STRUCTURE)
		for b in 9:
			_ball(Vector3(x + _rng.randf_range(-0.6, 0.6), _rng.randf_range(0.8, 3.3), -3.78 + _rng.randf_range(-0.04, 0.0)), Vector3.ONE * _rng.randf_range(0.03, 0.07), kit.glow(c.lerp(Color.WHITE, 0.6), 1.6), Kit.GLOW)
		kit.text(str(k + 1), 0.4, kit.glow(Color("f0fbff"), 1.8), _at(x, 0.32, -3.48))
		kit.bar(Vector3(x, 4.2, -4.7), Vector3(x, 5.0, -4.7), 0.16, kit.pipe, Kit.STRUCTURE, 10)
		_solid(x, -4.7, 2.4, 2.4, 4.3)
	kit.bar(Vector3(-7.8, 5.0, -4.7), Vector3(7.8, 5.0, -4.7), 0.2, kit.pipe, Kit.STRUCTURE, 12)
	for x in [-4.5, 1.5]: # valves
		kit.put(M.torus(0.28, 0.4), _paint("b02a20"), Transform3D(FLAT, Vector3(x, 5.0, -4.3)), Kit.STRUCTURE)
		kit.bar(Vector3(x, 5.0, -4.7), Vector3(x, 5.0, -4.3), 0.05, kit.steel)
	# the tap
	_counter(-3.4, -0.6, 5.0, _paint("d8e0e4", 0.15), _paint("3a6a80", 0.3))
	kit.bar(Vector3(-3.4, 1.65, -0.8), Vector3(-3.4, 2.6, -0.8), 0.07, kit.steel, Kit.STRUCTURE, 10)
	kit.bar(Vector3(-3.4, 2.6, -0.8), Vector3(-3.4, 2.6, -0.35), 0.07, kit.steel, Kit.STRUCTURE, 10)
	kit.bar(Vector3(-3.4, 2.6, -0.35), Vector3(-3.4, 2.35, -0.35), 0.06, kit.steel, Kit.STRUCTURE, 10)
	for k in 5:
		kit.put(M.cylinder(0.08, 0.06, 0.24, 14), kit.glow(clean, 0.6), _at(-5.4 + k * 0.28, 1.77, -0.55), Kit.GLOW)
	_person(_anyone(), -3.0, -2.2, 0.0, Color("2a7a9a"))
	_station(-3.0, 1.1, "Ask for a glass", ["Drink a glass"])
	# the control desk, and the bottles that go out
	_screen_desk(5.4, -0.9, 0.0, clean)
	_person("crowd_e", 5.4, 0.9, PI, Color("6e6a28"))
	_station(3.2, 1.9, "Talk to the engineer", BUY)
	_b(6.9, 0, 3.4, 1.3, 1.0, 4.6, kit.steel)
	_b(6.9, 1.0, 3.4, 1.0, 0.06, 4.6, kit.plastic)
	_solid(6.9, 3.4, 1.3, 4.6, 1.8)
	for k in 7:
		kit.put(M.cylinder(0.2, 0.2, 0.55, 14), kit.glow(clean, 0.5), _at(6.9, 1.34, 1.5 + k * 0.62), Kit.GLOW)
		kit.put(M.cylinder(0.08, 0.2, 0.16, 14), kit.glow(clean, 0.5), _at(6.9, 1.69, 1.5 + k * 0.62), Kit.GLOW)
		kit.put(M.cylinder(0.09, 0.09, 0.1, 12), _paint("f0f4f8"), _at(6.9, 1.8, 1.5 + k * 0.62), Kit.LITTER)
	for k in 3:
		_crate(-7.1, 1.6 + k * 1.3, 1.1)
	_crate(-7.1, 2.2, 0.9, 1.1)
	_sign(3, 0.4, 3.9, "PURE DROP", 0.6, accent)
	_sign(1, -1.6, 3.6, "DRINK IT", 0.5, accent)
	_tube(-3.4, 0.8, 3.0, Color("e8f8ff"), 1.8)
	_tube(3.6, 0.8, 3.0, Color("e8f8ff"), 1.8)
	_lamp(2.0, 2.4, -3.0, clean, 1.4, 6.0)

func _tea() -> void:
	_wire_table(3.3, 3.7, _city, "L", 0.0)
	var dark_wood := _paint("3a2416", 0.45)
	var paper := kit.glow(Color("ffdca8"), 0.8)
	# the moon in the back wall, with a branch before it
	var moon := Vector3(-2.2, 2.6, -5.9)
	_disc(M.cylinder(1.85, 1.85, 0.08, 48), moon, kit.glow(Color("fff0c8"), 1.5))
	_disc(M.torus(1.82, 2.02), moon, dark_wood, Kit.STRUCTURE)
	var twig := _paint("2a1a14", 0.9)
	var bough := [moon + Vector3(1.9, -1.2, 0.2), moon + Vector3(0.9, -0.5, 0.25), moon + Vector3(0.1, 0.1, 0.25), moon + Vector3(-0.9, 0.3, 0.25)]
	for k in 3:
		kit.bar(bough[k], bough[k + 1], 0.07 - k * 0.018, twig, Kit.STRUCTURE, 8)
	for k in 22:
		var on: Vector3 = bough[1 + k % 3]
		_ball(on + Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.15, 0.45), 0.04), Vector3(0.09, 0.09, 0.04), kit.glow(Color("ff9ab0"), 0.9), Kit.LITTER)
	_lamp(-2.2, 2.8, -4.6, Color("fff0d0"), 1.6, 8.0)
	for s in [-6.05, 1.55]: # paper screens to both sides of it
		for k in 2:
			var x: float = s + (k - 0.5) * 1.15
			kit.box(Vector3(1.02, 3.3, 0.04), paper, _at(x, 1.85, -5.86), Kit.GLOW)
			for y in 5:
				kit.box(Vector3(1.1, 0.05, 0.07), dark_wood, _at(x, 0.25 + y * 0.8, -5.84), Kit.STRUCTURE)
			for e in 3:
				kit.box(Vector3(0.05, 3.3, 0.07), dark_wood, _at(x - 0.52 + e * 0.52, 1.85, -5.84), Kit.STRUCTURE)
	# mats with low tables, and one party that has been here since noon
	for e in [[-4.7, 0.6], [-4.7, 3.7]]:
		_rug(e[0], e[1], 3.9, 2.7, "8a9a58")
		kit.put(M.rounded_box(1.8, 0.12, 1.1, 0.12, 0.04), dark_wood, _at(e[0], 0.72, e[1]), Kit.STRUCTURE)
		for s in [-0.7, 0.7]:
			_b(e[0] + s, 0, e[1], 0.12, 0.72, 0.9, dark_wood)
		_solid(e[0], e[1], 1.8, 1.1, 0.9)
		for s in [-1.0, 1.0]:
			kit.put(M.rounded_box(0.7, 0.16, 0.7, 0.2, 0.07), _paint("a83a2c", 0.9), _at(e[0] + s * 1.4, 0.02, e[1]), Kit.STRUCTURE)
			kit.put(M.cylinder(0.09, 0.06, 0.12, 14), _paint("e8e0d0", 0.3), _at(e[0] + s * 0.45, 0.9, e[1]), Kit.LITTER)
		kit.put(M.sphere(0.2), _paint("38403c", 0.4, 0.4), _at(e[0], 0.98, e[1]), Kit.STRUCTURE)
		kit.steam(Vector3(e[0], 1.15, e[1]), 0.8)
	_person("crowd_h", -2.2, -2.9, 0.0, Color("8a3a4a"))
	_station(-2.2, -0.9, "Take a seat", ["Take tea"])
	# the counter with a hundred kinds of leaf
	_counter(4.6, -1.8, 3.8, dark_wood, _paint("6a3020"))
	for k in 3:
		kit.put(M.sphere(0.24), _paint(["38403c", "7a2a20", "3a5a6a"][k], 0.35, 0.2), _at(3.4 + k * 0.7, 1.85, -1.8), Kit.STRUCTURE)
		kit.bar(Vector3(3.6 + k * 0.7, 1.85, -1.75), Vector3(3.78 + k * 0.7, 2.0, -1.72), 0.035, kit.dark)
	kit.steam(Vector3(3.4, 2.05, -1.8), 0.9)
	_person("crowd_c", 4.6, -3.3, 0.0, Color("4a5a3a"))
	_station(4.6, -0.1, "Talk to the tea master", BUY)
	_shelf(4.7, -5.4, 0, 4.0, 3.4, 1)
	_plant(6.1, 4.9, 1.8)
	_bench(6.1, 2.2, -PI / 2, 2.6, _paint("7a8a4a", 0.9))
	_sign(3, 0.0, 3.6, "PAPER MOON", 0.5, accent)
	for p in [[-4.7, 0.6, 0.42], [-4.7, 3.7, 0.36], [1.4, -3.0, 0.5], [4.2, 1.4, 0.4]]:
		_ball(Vector3(p[0], 3.7, p[1]), Vector3(p[2], p[2] * 1.1, p[2]), kit.glow(Color("ffb060"), 1.0), Kit.GLOW)
		kit.bar(Vector3(p[0], 3.7, p[1]), Vector3(p[0], size.y, p[1]), 0.015, kit.cable_mat)
		_lamp(p[0], 2.9, p[1], Color("ffc080"), 1.2, 6.5)

func _dream() -> void:
	var white := _paint("d0d4e4", 0.25, 0.1)
	# stars overhead
	for k in 60:
		kit.put(M.sphere(0.02 + 0.03 * _rng.randf()), kit.glow([Color("ffffff"), Color("b8a0ff"), Color("80e0ff")][k % 3], 3.0), _at(_rng.randf_range(-7.6, 7.6), size.y - 0.06, _rng.randf_range(-6.6, 6.6)), Kit.GLOW)
	# four closed pods along the sides, each with somebody's dream in it
	for k in 4:
		var s := -1.0 if k < 2 else 1.0
		var at := Vector3(s * 6.4, 0, -0.6 + (k % 2) * 3.6)
		var c := [Color("5ab0ff"), Color("ff8ac0"), Color("8affc0"), Color("ffc070")][k] as Color
		kit.put(M.rounded_box(2.4, 0.75, 2.2, 0.5, 0.12), white, _at(at.x, 0, at.z), Kit.STRUCTURE)
		_ball(at + Vector3(0, 0.8, 0), Vector3(1.08, 0.78, 0.95), kit.glow(c, 0.55), Kit.GLOW)
		for n in 3:
			kit.put(M.torus(0.985, 1.045), white, Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(0.8, 1.0, 0.98)), at + Vector3((n - 1) * 0.5, 0.8, 0)), Kit.STRUCTURE)
		kit.box(Vector3(0.04, 0.12, 1.2), kit.glow(c, 2.4), _at(at.x - s * 1.21, 0.4, at.z), Kit.GLOW)
		_solid(at.x, at.z, 2.4, 2.2, 1.6)
	# the free couch, under rings that hum
	var bed := _at(-2.6, 0, -4.0)
	_bed_on(bed, 2.3)
	_solid(-2.6, -4.0, 2.5, 3.95, 1.0)
	for n in 4:
		kit.put(M.torus(1.5 - n * 0.32, 1.56 - n * 0.32), kit.glow(accent.lerp(Color("5ae0ff"), n / 3.0), 2.8), _at(-2.6, 3.4 + n * 0.22, -4.6), Kit.GLOW)
	kit.bar(Vector3(-2.6, 4.0, -4.6), Vector3(-2.6, size.y, -4.6), 0.05, kit.steel, Kit.STRUCTURE)
	_lamp(-2.6, 3.0, -4.0, Color("c8b8ff"), 1.8, 7.0)
	_station(-0.3, -3.4, "Lie down", ["Dream for an hour"])
	stations[-1].stage = _sleeper(bed, 0.9, 2.3, "4a3a8a", [Vector3(2.9, 2.7, 3.0), Vector3(0, 0.9, -0.4)])
	_person("crowd_d", 0.9, -5.7, 0.0, Color("c8cce0"))
	# reception
	_counter(4.4, -3.4, 4.0, white, _paint("3a3468", 0.3))
	_person("crowd_g", 4.4, -4.9, 0.0, Color("5a4a9a"))
	_station(4.4, -1.7, "Talk to the dream keeper", BUY)
	_disc(M.cylinder(1.25, 1.25, 0.06, 40), Vector3(4.4, 3.4, -6.85), kit.glow(Color("2a2060"), 0.8))
	for n in 2:
		_disc(M.torus(1.2 + n * 0.3, 1.26 + n * 0.3), Vector3(4.4, 3.4, -6.8), kit.glow(accent, 2.4))
	var lid := []
	for k in 9:
		var a := PI + PI * k / 8.0
		lid.append(Vector3(4.4 + cos(a) * 0.7, 3.5 + sin(a) * 0.35, -6.72))
	for k in 8:
		kit.bar(lid[k], lid[k + 1], 0.05, kit.glow(Color.WHITE, 2.6), Kit.GLOW, 6)
	_sign(0, 1.2, 4.3, "LUCID", 0.6, accent)
	_rug(0, 2.0, 4.4, 4.4, "4a4080")
	_plant(-6.9, 5.7, 1.8)
	_plant(6.9, 5.7, 1.8)
	_lamp(-3.4, 3.6, 1.6, Color("a090ff"), 1.6, 8.0)
	_lamp(3.6, 3.6, 1.6, Color("90c0ff"), 1.6, 8.0)

func _hive() -> void:
	_wire_table(-2.6, 4.4, _city, "G", 0.0)
	var wood := _paint("7a5428", 0.5)
	var wax := _paint("b8802c", 0.4)
	var honey := Color("ffae20")
	# the comb that fills the back wall
	var r := 0.46
	for row in 6:
		for k in 9:
			var x := -6.4 + k * r * 1.8 + (r * 0.9 if row % 2 else 0.0)
			var at := Vector3(x, 0.9 + row * r * 1.56, -6.2)
			_disc(M.cylinder(r, r, 0.5, 6), at, wax, Kit.STRUCTURE)
			_disc(M.cylinder(r * 0.8, r * 0.8, 0.03, 6), at + Vector3(0, 0, 0.26), kit.glow(honey, 1.5 if (row * 3 + k * 2) % 5 < 3 else 0.25))
	_solid(-3.1, -6.2, 7.4, 0.7, 4.6)
	# hives on legs, and the machines that live in them
	for e in [[-5.4, -2.2], [-5.4, 0.9], [-5.4, 4.0], [-2.3, -2.9]]:
		for n in 3:
			kit.put(M.cylinder(0.72, 0.72, 0.52, 6), wood if n % 2 else wax, _at(e[0], 0.85 + n * 0.54, e[1]), Kit.STRUCTURE)
			kit.put(M.cylinder(0.75, 0.75, 0.04, 6), kit.glow(honey, 1.6), _at(e[0], 1.12 + n * 0.54, e[1]), Kit.GLOW)
		kit.put(M.cylinder(0.1, 0.84, 0.45, 6), wood, _at(e[0], 2.42, e[1]), Kit.STRUCTURE)
		for a in 3:
			kit.bar(Vector3(e[0] + cos(a * TAU / 3) * 0.6, 0, e[1] + sin(a * TAU / 3) * 0.6), Vector3(e[0] + cos(a * TAU / 3) * 0.45, 0.65, e[1] + sin(a * TAU / 3) * 0.45), 0.05, kit.steel, Kit.STRUCTURE)
		_solid(e[0], e[1], 1.5, 1.5, 2.6)
		for b in 3:
			var ring := Node3D.new()
			add_child(ring)
			ring.position = Vector3(e[0], 1.7 + b * 0.55, e[1])
			ring.rotation = Vector3(0.2 * (b - 1), b * 2.1, 0.15)
			var far := 1.0 + b * 0.16
			var body := M.add(ring, M.sphere(1.0), M.pbr(Color("e8a820"), 0.3), Vector3(far, 0, 0), false)
			body.scale = Vector3(0.05, 0.05, 0.085)
			M.add(ring, M.sphere(1.0), M.pbr(Color("18141c"), 0.4), Vector3(far, 0, -0.03), false).scale = Vector3(0.052, 0.052, 0.02)
			M.add(ring, M.sphere(0.022), M.neon(Color("60e8ff"), 3.0), Vector3(far, 0.02, -0.085), false)
			M.add(ring, M.sphere(1.0), M.neon(Color("d8f4ff"), 0.6), Vector3(far, 0.06, 0.01), false).scale = Vector3(0.13, 0.01, 0.04)
			_spin.append({"node": ring, "speed": 1.1 + 0.5 * b})
	# the drum that spins the honey out
	kit.put(M.cylinder(0.85, 0.85, 1.5, 28), kit.steel, _at(1.7, 0.95, -5.2), Kit.STRUCTURE)
	kit.put(M.cylinder(0.78, 0.78, 0.05, 28), kit.glow(honey, 1.2), _at(1.7, 1.7, -5.2), Kit.GLOW)
	kit.bar(Vector3(1.7, 0.45, -4.4), Vector3(1.7, 0.45, -4.1), 0.07, kit.steel, Kit.STRUCTURE)
	_solid(1.7, -5.2, 1.7, 1.7, 1.8)
	_counter(4.6, -2.2, 4.2, wood, _paint("8a6a30"))
	for k in 7:
		var x := 2.9 + k * 0.32
		kit.put(M.cylinder(0.12, 0.12, 0.26, 14), kit.glow(honey, 0.9), _at(x, 1.79, -2.2), Kit.GLOW)
		kit.put(M.cylinder(0.13, 0.13, 0.06, 14), _paint("e8dcc0"), _at(x, 1.95, -2.2), Kit.LITTER)
	_person("crowd_d", 3.7, -3.8, 0.0, Color("c8a050"))
	_station(3.7, -0.5, "Talk to the bee keeper", BUY)
	_person("crowd_h", 5.3, 3.4, -PI / 2, Color("8a6a2a"))
	_station(3.3, 3.4, "Taste the honey", ["Drink warm"])
	_shelf(5.0, -5.9, 0, 4.0, 3.4, 1)
	_plant(6.6, 5.2, 2.2)
	_plant(6.7, 0.8, 1.8)
	_sign(3, 0.4, 3.9, "GOLDEN HIVE", 0.55, accent)
	for x in [-3.6, 2.6]:
		_pendant(x, 4.0, 0.6, Color("ffd890"), 2.0, 9.5)
	_lamp(-3.4, 2.8, -4.4, honey, 1.8, 7.0)

func _forge() -> void:
	var fire := Color("ff7a20")
	# the furnace, with its mouth open
	_b(-4.6, 0, -5.9, 5.4, 4.2, 2.8, _paint("4a342a", 0.85))
	_b(-4.6, 4.2, -6.1, 2.4, 2.8, 1.8, kit.rusty)
	for y in [0.6, 3.6]:
		_b(-4.6, y, -4.48, 5.5, 0.22, 0.12, kit.rusty)
	kit.box(Vector3(2.6, 1.7, 0.06), kit.glow(fire, 4.2), _at(-4.6, 1.95, -4.48), Kit.GLOW)
	kit.box(Vector3(1.7, 0.8, 0.06), kit.glow(Color("ffd880"), 6.0), _at(-4.6, 1.7, -4.45), Kit.GLOW)
	for s in [-1.0, 1.0]:
		_b(-4.6 + s * 1.5, 1.0, -4.42, 0.3, 2.0, 0.24, kit.dark)
	_b(-4.6, 2.85, -4.42, 3.3, 0.26, 0.24, kit.dark)
	_solid(-4.6, -5.9, 5.5, 3.0, 5.0)
	_lamp(-4.6, 2.2, -3.4, fire, 3.4, 11.0)
	# the crucible on its rail, and the pour
	for z in [-2.6, -1.5]:
		_b(0, 5.9, z, 17.4, 0.3, 0.3, kit.yellow)
	_b(0.4, 5.7, -2.05, 1.5, 0.42, 1.7, kit.dark)
	for s in [-1.0, 1.0]:
		kit.bar(Vector3(0.4 + s * 0.75, 5.7, -2.05), Vector3(0.4 + s * 0.75, 3.9, -2.05), 0.04, kit.steel, Kit.STRUCTURE)
	var pot := Transform3D(Basis(Vector3.BACK, 0.6), Vector3(0.4, 3.7, -2.05))
	kit.put(M.cylinder(0.85, 0.6, 1.3, 24), _paint("75665c", 0.7, 0.3), pot, Kit.STRUCTURE)
	kit.put(M.cylinder(0.66, 0.66, 0.03, 24), kit.glow(Color("ff9a30"), 3.6), pot.translated_local(Vector3(0, 0.64, 0)), Kit.GLOW)
	kit.put(M.cylinder(0.1, 0.06, 2.6, 10), kit.glow(Color("ffb040"), 6.0), _at(-0.75, 2.45, -2.05), Kit.GLOW)
	_b(-0.75, 0.0, -2.05, 1.9, 1.1, 1.4, kit.rusty)
	_b(-0.75, 1.1, -2.05, 1.5, 0.06, 1.0, kit.glow(Color("ff9a30"), 4.5))
	_solid(-0.75, -2.05, 2.0, 1.5, 4.0)
	_lamp(-0.6, 2.4, -0.9, Color("ffa040"), 2.6, 8.0)
	_station(-1.6, 1.5, "Watch the metal", ["Watch a pour"])
	stations[-1].stage = {"kind": "solo", "look": SPOT + Vector3(-0.75, 0, -2.05)}
	# what comes in: the arms and heads of machines nobody needs
	for k in 26:
		var a := _rng.randf() * TAU
		var far := _rng.randf_range(0.0, 1.5)
		var at := Transform3D(Basis.from_euler(Vector3(_rng.randf() * TAU, a, 0.4)), Vector3(-7.0 + cos(a) * far * 0.8, 0.25 + (1.5 - far) * 0.8, 1.6 + sin(a) * far * 1.5))
		match k % 4:
			0: kit.put(M.rounded_box(0.6, 0.55, 0.5, 0.14, 0.08), kit.steel, at, Kit.STRUCTURE)
			1: kit.put(M.capsule(0.12, 1.1), kit.rusty, at, Kit.STRUCTURE)
			2: kit.box(Vector3(0.8, 0.1, 0.6), kit.yellow, at, Kit.STRUCTURE)
			3: kit.put(M.torus(0.2, 0.36), kit.plastic, at, Kit.STRUCTURE)
	_ball(Vector3(-7.0, 0.0, 1.6), Vector3(1.4, 1.3, 2.1), kit.rusty)
	_solid(-7.0, 1.6, 2.8, 4.2, 1.8)
	# what goes out: bars, still warm
	for n in 3:
		for k in 5 - n:
			var warm := n == 2 or k == 1
			kit.put(M.rounded_box(1.5, 0.24, 0.34, 0.05, 0.03), kit.worn(Color("ff8a4a"), 0.5, 0.2, 0.0) if warm else kit.steel, _at(7.3, 0.12 + n * 0.26, 2.0 + k * 0.42 + n * 0.21), Kit.STRUCTURE)
	_solid(7.3, 2.85, 1.7, 2.3, 1.0)
	_counter(5.6, -3.6, 4.4, kit.steel, kit.rusty)
	_person("crowd_e", 5.4, -5.2, 0.0, Color("6e3a20"))
	_station(5.4, -1.8, "Talk to the forge master", BUY)
	_person("crowd_a", 1.7, 0.4, -2.2, Color("5a4a3a"))
	_shelf(5.6, -6.9, 0, 5.6, 3.6, 3)
	kit.barrels(7.6, 5.6, 3)
	_sign(3, 0.6, 4.6, "PHOENIX FORGE", 0.6, accent)
	_duct(3.4)
	_pendant(5.4, 4.8, -0.8, Color("ffd0a0"), 2.2, 10.0)
	_pendant(-3.4, 4.8, 3.4, Color("ffd0a0"), 1.8, 9.0)
	kit.steam(Vector3(-0.75, 1.2, -2.05), 2.2)

## A lobster in a tank, `l` long.
func _crawler(at: Transform3D, l: float, skin: Dictionary) -> void:
	kit.put(M.sphere(1.0), skin, at * Transform3D(Basis.from_scale(Vector3(0.17, 0.14, 0.26) * l), Vector3(0, 0.14, 0.1) * l), Kit.STRUCTURE)
	for k in 4:
		kit.put(M.sphere(1.0), skin, at * Transform3D(Basis.from_scale(Vector3(0.14 - k * 0.018, 0.1, 0.09) * l), Vector3(0, 0.12 - k * 0.01, -0.12 - k * 0.11) * l), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.bar(at * (Vector3(s * 0.12, 0.13, 0.28) * l), at * (Vector3(s * 0.28, 0.14, 0.46) * l), 0.035 * l, skin, Kit.STRUCTURE, 6)
		kit.put(M.sphere(1.0), skin, at * Transform3D(Basis.from_scale(Vector3(0.085, 0.06, 0.17) * l), Vector3(s * 0.27, 0.14, 0.6) * l), Kit.STRUCTURE)
		for k in 3:
			kit.bar(at * (Vector3(s * 0.12, 0.12, 0.16 - k * 0.12) * l), at * (Vector3(s * 0.32, 0.0, 0.2 - k * 0.16) * l), 0.016 * l, skin, Kit.STRUCTURE, 5)

func _lobster() -> void:
	var sea := Color("2a9ad8")
	var shell := kit.worn(Color("2a78e0"), 0.25, 0.2, 0.0)
	var kelp := _paint("3a7a40", 0.7)
	# glass from wall to wall: one tank at the back, one on the left
	for e in [[_at(-1.6, 0, -6.0), 12.6], [_at(-7.4, 0, 1.4, PI / 2), 8.4]]:
		var f: Transform3D = e[0]
		var w: float = e[1]
		kit.box(Vector3(w, 0.8, 1.5), _paint("2c3e48", 0.5, 0.3), f.translated_local(Vector3(0, 0.4, 0)), Kit.STRUCTURE)
		kit.box(Vector3(w, 0.08, 1.3), _paint("a89468", 0.95), f.translated_local(Vector3(0, 0.86, 0)), Kit.STRUCTURE)
		kit.box(Vector3(w, 2.5, 0.06), kit.glow(sea.darkened(0.3), 0.7), f.translated_local(Vector3(0, 2.1, -0.66)), Kit.GLOW)
		kit.box(Vector3(w, 0.3, 1.5), _paint("2c3e48", 0.5, 0.3), f.translated_local(Vector3(0, 3.5, 0)), Kit.STRUCTURE)
		kit.box(Vector3(w - 0.4, 0.05, 0.3), kit.glow(Color("a8ecff"), 3.0), f.translated_local(Vector3(0, 3.33, 0.2)), Kit.GLOW)
		var n := int(w / 2.1)
		for k in n + 1:
			kit.box(Vector3(0.12, 2.6, 0.12), kit.steel, f.translated_local(Vector3(-w * 0.5 + k * w / n, 2.1, 0.7)), Kit.STRUCTURE)
		_pane(f.translated_local(Vector3(0, 0, 0.7)), w, 2.5, 0.88)
		for k in n:
			var x := -w * 0.5 + (k + 0.5) * w / n
			_crawler(f * Transform3D(Basis(Vector3.UP, _rng.randf_range(-1.2, 1.2)), Vector3(x + _rng.randf_range(-0.3, 0.3), 0.9, 0.1)), _rng.randf_range(1.15, 1.6), shell)
			_ball(f * Vector3(x + 0.75, 0.95, -0.35), Vector3(0.38, 0.3, 0.26), _paint("56626a", 0.9))
			for s in 3: # kelp
				var foot := f * Vector3(x - 0.6 + s * 0.22, 0.88, -0.4)
				for g in 4:
					kit.bar(foot + Vector3(0.09 * sin(g * 1.6 + s), g * 0.5, 0), foot + Vector3(0.09 * sin(g * 1.6 + 1.6 + s), g * 0.5 + 0.5, 0), 0.05 - g * 0.008, kelp, Kit.LITTER)
			for b in 5:
				_ball(f * Vector3(x + _rng.randf_range(-0.9, 0.9), _rng.randf_range(1.2, 3.2), -0.5), Vector3.ONE * _rng.randf_range(0.025, 0.05), kit.glow(Color("d8f8ff"), 2.0), Kit.GLOW)
		_solid_at(f, w, 1.6, 3.6)
	for k in 6: # small fish keep the glass clean
		_fish(["ffb040", "ff7a5a", "ffe070"][k % 3], "fff0d8", Vector3(-1.6 + (k % 3 - 1) * 3.2, 1.7 + 0.22 * k, -5.95), Vector2(1.5 + 0.25 * k, 0.3), (0.5 - 0.04 * k) * (1.0 if k % 2 else -1.0), k * 1.3, 0.11)
	for x in [-5.0, 1.8]:
		_lamp(x, 2.6, -4.4, Color("60c8ff"), 1.6, 7.0)
	_lamp(-5.6, 2.6, 1.4, Color("60c8ff"), 1.4, 7.0)
	# the grill
	_counter(-1.6, -1.2, 4.6, kit.steel, _paint("2a5a70"))
	_b(-3.0, 1.65, -1.2, 1.5, 0.16, 0.8, kit.dark)
	kit.box(Vector3(1.3, 0.03, 0.6), kit.glow(Color("ff6a28"), 2.0), _at(-3.0, 1.83, -1.2), Kit.GLOW)
	for k in 6:
		kit.bar(Vector3(-3.55 + k * 0.22, 1.9, -1.55), Vector3(-3.55 + k * 0.22, 1.9, -0.85), 0.035, _paint("c87a3a", 0.5), Kit.LITTER, 6)
	kit.steam(Vector3(-3.0, 1.9, -1.2), 1.4)
	_person("crowd_b", -0.3, -2.7, 0.0, Color("d8dce0"))
	_station(-0.3, 0.5, "Order from the grill", ["Eat a grilled"])
	# the desk, with today's catch on ice
	_counter(6.0, -1.6, 3.8, kit.steel, _paint("2a5a70"), -PI / 2)
	_person("crowd_e", 7.4, -1.8, -PI / 2, Color("2a4a7a"))
	_station(4.3, -1.8, "Talk to the farmer", BUY)
	for k in 2:
		_b(7.5, 0, 2.2 + k * 1.7, 1.4, 0.95, 1.4, _paint("d8e4e8", 0.5))
		_b(7.5, 0.95, 2.2 + k * 1.7, 1.2, 0.08, 1.2, kit.glow(Color("c8ecff"), 0.4))
		_crawler(_at(7.5, 1.03, 2.2 + k * 1.7, -1.2), 1.0, shell)
		_solid(7.5, 2.2 + k * 1.7, 1.4, 1.4, 1.3)
	_table(2.6, 3.0, 0.7)
	_person(_anyone(), 3.6, 4.2, -2.4, _coat())
	_sign(3, -1.0, 3.9, "BLUE LOBSTER", 0.55, accent)
	_pendant(-1.4, 4.2, 1.0, Color("ffe0b8"), 2.0, 9.0)
	_pendant(4.6, 4.2, 0.6, Color("ffe0b8"), 2.0, 9.0)
