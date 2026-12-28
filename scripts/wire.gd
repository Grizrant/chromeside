extends "res://scripts/interior.gd"
## The Chromewire: the network under the city, drawn as a map one can walk through, one district at a time (WireMap.DISTRICTS).
## It stands in for a room while the player is in it, so walking, the camera and "E" work as they do indoors. The save still says
## that the player is in the room with the terminal, which is where their body is. What differs between districts is in wire_map.gd and wire_twists.gd.

const Twists := preload("res://scripts/wire_twists.gd")
const Lock := preload("res://scripts/wire_lock.gd")
const SKIN := preload("res://shaders/wire.gdshader")
const FLOOR := preload("res://shaders/wire_floor.gdshader")
const LINE := preload("res://shaders/wire_line.gdshader")
const RAIN := preload("res://shaders/wire_rain.gdshader")
const BEAM := preload("res://shaders/wire_beam.gdshader")
const WALL := preload("res://shaders/wire_wall.gdshader")
const HOLO := preload("res://shaders/hologram.gdshader")

const TRACE := 110.0 # seconds until they find you
const MISS := 5.0 # what a missed gap costs
const BITE := 14.0 # and what a watcher does
const OPEN := Color("5dff8a")
const UI_DIM := Color("a49fd0")
const TEAL := Color("22d8c8")
const SHUT := Color("5a6a9a") # nodes that cannot be opened yet
const DOOR := Color("40e8ff") # the exit and open gates

var main
var left := TRACE
var hunted := true # with minigames off nobody is after you
var district := ""
var map: Dictionary # of this district, from WireMap.DISTRICTS
## The whole run, handed on from district to district: `loot`, the districts whose data the player carries, and `clocks`, what is left of
## the trace in each district they have been in.
var run: Dictionary
var twists: Array = [] # of this district, none while nobody is after the player
var over := false
var facing := 0.0 # how the player comes in
var nodes := {} # id -> {pos, gem, beam, ring, label}
var watchers: Array = [] # {node, path, along, way, wait}
var wires: Array = [] # {ends, path, mat}
var zones := {} # id -> {rect, wall, label, gates}: the parts behind a firewall, around the middle
var _walls: ShaderMaterial
var _ground: ShaderMaterial
var _safe := 0.0 # seconds without watchers after a bite
var _holo: Array = [] # the meshes of the player that glow
var _panel: PanelContainer
var _meter: ProgressBar
var _fill: StyleBoxFlat
var _head: Label
var _todo: Label
var _tick := 0

## `from` is where one comes in: "exit" or a gate.
func lay(m, d: String, from: String, run_: Dictionary) -> void:
	main = m
	district = d
	map = WireMap.DISTRICTS[d]
	run = run_
	kind = "wire"
	accent = Color(map.c)
	position = SPOT
	size = Vector3(map.area.size.x, 160.0, map.area.size.y)
	hunted = main.st.games_on()
	left = run.clocks.get(d, TRACE)
	solids = WireMap.boxes(main.city, d)
	kit = Kit.new(self, main.city.font, main.city._grime, _rng) # empty, but walking asks it what is in the way
	way_out = Vector3(0, -9999, 0) # the exit is a node like the others
	_walls = _shade(SKIN, {"color": accent, "rise": 0.0, "power": 1.05})
	M.add(self, WireMap.mesh(solids), _walls, Vector3.ZERO, false).custom_aabb = AABB(-size, size * 2.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(size.x, size.z) + Vector2(240, 240)
	var spot := _local(from)
	_ground = _shade(FLOOR, {"color": Color("148c99").lerp(accent, 0.3), "start": Vector2(spot.x, spot.z), "ring": 0.0})
	M.add(self, plane, _ground, Vector3.ZERO, false)
	_border()
	var grid := WireMap.grid(solids, d)
	var narrow := WireMap.grid(solids, d, 0.9)
	for id in WireMap.places(d):
		_node(id)
	for ends in map.wires:
		var way := WireMap.path(narrow if ends.any(func(id): return id.begins_with("gate:")) else grid, _local(ends[0]), _local(ends[1]))
		var mat := _shade(LINE, {})
		M.add(self, _ribbon(way), mat, Vector3(0, 0.07, 0), false)
		wires.append({"ends": ends, "path": way, "mat": mat})
	for id in map.zones:
		_zone(id)
	if hunted:
		for k in map.watch + (map.more if main.st.cracked(d) else []): # more of them once they know you
			_watcher(wires[k].path)
		for what in map.twists:
			twists.append(Twists.make(what, self))
	_code()
	_hud()
	_paint_all()
	# a few steps away from where one comes in, looking where there is the most free street, rather towards the middle than not
	spawn = spot + Vector3(0, 0, 3.0)
	var best := -INF
	for a in 16:
		var way := Vector3(sin(a * TAU / 16.0), 0, cos(a * TAU / 16.0))
		var far := 0.0
		while far < 40.0 and not walled(SPOT + spot + way * (far + 2.0), 0.8):
			far += 2.0
		var good := far + 10.0 * way.dot(-spot.normalized())
		if good > best and not blocked(SPOT + spot + way * 3.4, 0.8):
			best = good
			spawn = spot + way * 3.4
			facing = a * TAU / 16.0

func _local(id: String) -> Vector3:
	return WireMap.spot(main.city, district, id) - WireMap.middle(district)

func _shade(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for k in values:
		m.set_shader_parameter(k, values[k])
	return m

## A low glowing fence where the wired part ends.
func _border() -> void:
	var h := Vector2(size.x, size.z) * 0.5
	var ends := PackedVector3Array([Vector3(-h.x, 0, -h.y), Vector3(h.x, 0, -h.y), Vector3(h.x, 0, h.y), Vector3(-h.x, 0, h.y), Vector3(-h.x, 0, -h.y)])
	for y in [0.1, 1.2, 2.4]:
		M.add(self, _ribbon(ends, 0.22), _shade(LINE, {"color": Color("ff3d8b") * 0.7, "speed": 3.0}), Vector3(0, y, 0), false)

func _ribbon(way: PackedVector3Array, half := 0.45) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gone := 0.0
	for k in way.size() - 1:
		var a := way[k]
		var b := way[k + 1]
		var d := (b - a)
		if d.length() < 0.01:
			continue
		var side := d.normalized().cross(Vector3.UP) * half
		for v in [[a - side, 0.0, 0.0], [a + side, 0.0, 1.0], [b + side, 1.0, 1.0], [a - side, 0.0, 0.0], [b + side, 1.0, 1.0], [b - side, 1.0, 0.0]]:
			tool.set_uv(Vector2(gone + v[1] * d.length(), v[2]))
			tool.add_vertex(v[0])
		gone += d.length()
	return tool.commit()

func _node(id: String, at := _local(id), big := 1.5 if id == "root" else 1.0) -> void:
	var gate := id.begins_with("gate:")
	var n := {"pos": at}
	n.ring = M.add(self, M.torus(1.5 * big, 1.62 * big), _shade(SKIN, {"width": 9.0, "power": 1.0}), at + Vector3(0, 0.1, 0), false)
	var cube := WireMap.mesh([AABB(Vector3.ONE * -0.55 * big, Vector3.ONE * 1.1 * big)] as Array[AABB])
	n.gem = M.add(self, cube, _shade(SKIN, {"width": 0.07}), at + Vector3(0, 4.4 + big, 0), false)
	if gate: # a ring to walk into
		var hoop := M.add(self, M.torus(2.5, 2.75), _shade(SKIN, {"width": 9.0, "power": 1.0}), at + Vector3(0, 2.6, 0), false)
		hoop.rotation = Vector3(0, 0, PI / 2)
		n.hoop = hoop
		n.gem.visible = false
	n.beam = M.add(self, M.cylinder(0.5 * big, 0.9 * big, 46.0, 24), _shade(BEAM, {}), at + Vector3(0, 23, 0), false)
	n.label = _words(at + Vector3(0, 7.6 + big, 0), self)
	nodes[id] = n

## Words that stay the same size and can be read through walls.
func _words(at: Vector3, on: Node3D) -> Label3D:
	var l := Label3D.new()
	l.font = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	l.font_size = 96
	l.pixel_size = 0.00034
	l.fixed_size = true
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 22
	l.position = at
	on.add_child(l)
	return l

## A firewall across the streets, with its level over every place where a wire goes through.
func _zone(id: String) -> void:
	var z: Dictionary = map.zones[id]
	var m: Vector2 = map.area.get_center()
	var a: Vector2 = z.wall[0] - m
	var b: Vector2 = z.wall[1] - m
	var rect := Rect2(z.rect.position - m, z.rect.size)
	var out := (b - a).orthogonal().normalized() # to the side one comes from
	if rect.has_point((a + b) * 0.5 + out):
		out = -out
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		var p := a.lerp(b, c.x)
		tool.set_uv(Vector2(c.x * a.distance_to(b), c.y * FIREWALL))
		tool.set_uv2(Vector2(a.distance_to(b), FIREWALL))
		tool.add_vertex(Vector3(p.x, c.y * FIREWALL, p.y))
	var node := Node3D.new()
	add_child(node)
	M.add(node, tool.commit(), _shade(WALL, {}), Vector3.ZERO, false)
	var gates := []
	var signs := []
	for w in wires:
		for k in w.path.size() - 1:
			var hit = Geometry2D.segment_intersects_segment(Vector2(w.path[k].x, w.path[k].z), Vector2(w.path[k + 1].x, w.path[k + 1].z), a, b)
			if hit == null or gates.any(func(g): return g.distance_to(Vector3(hit.x, 0, hit.y)) < 6.0):
				continue
			gates.append(Vector3(hit.x, 0, hit.y))
			var l := _words(Vector3(hit.x, 3.6, hit.y), node)
			l.text = "FIREWALL\nTECH %d" % z.tech
			l.modulate = Color("d890ff")
			signs.append(l)
	zones[id] = {"rect": rect, "node": node, "signs": signs, "gates": gates.map(func(g): return g + Vector3(out.x, 0, out.y) * 1.5)}

const FIREWALL := 13.0 # how high they are

func closed(id: String) -> bool:
	return not main.st.gets_past(map.zones[id].tech, district)

## Whether a node lies behind a firewall that is still up.
func behind(node: String) -> bool:
	return not main.st.gets_past(WireMap.need(district, node), district)

## The firewalls stop people, but neither the camera nor the watchers.
func blocked(at: Vector3, r: float, but = null) -> bool:
	for id in zones:
		if closed(id) and zones[id].rect.grow(r).has_point(Vector2(at.x - SPOT.x, at.z - SPOT.z)):
			return true
	return super(at, r, but) or twists.any(func(t): return t.blocks(at - SPOT, r))

## Whether a building is in the way, whatever else is.
func walled(at: Vector3, r: float) -> bool:
	return super.blocked(at, r)

func _watcher(way: PackedVector3Array) -> void:
	var body := Node3D.new()
	add_child(body)
	var red := Color("ff2440")
	M.add(body, M.sphere(0.55), _shade(SKIN, {"color": red, "width": 9.0, "power": 2.2}), Vector3(0, 1.7, 0), false)
	for k in 2:
		M.add(body, M.torus(1.0 + k * 0.5, 1.08 + k * 0.5), _shade(SKIN, {"color": red, "width": 9.0}), Vector3(0, 1.7, 0), false)
	M.add(body, M.torus(REACH - 0.12, REACH), _shade(SKIN, {"color": red, "width": 9.0, "power": 1.0}), Vector3(0, 0.12, 0), false)
	var total := 0.0
	for k in way.size() - 1:
		total += way[k].distance_to(way[k + 1])
	watchers.append({"node": body, "path": way, "long": total, "along": total * randf_range(0.45, 0.75), "way": 1.0 if randf() < 0.5 else -1.0, "wait": 0.0})

const REACH := 2.5

func _point(way: PackedVector3Array, along: float) -> Vector3:
	for k in way.size() - 1:
		var d := way[k].distance_to(way[k + 1])
		if along <= d and d > 0.0:
			return way[k].lerp(way[k + 1], along / d)
		along -= d
	return way[-1]

func _code() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 44.0)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = 220
	for k in 220:
		many.set_instance_transform(k, Transform3D(Basis(), Vector3(randf_range(-1, 1) * (size.x * 0.5 + 60), 34.0, randf_range(-1, 1) * (size.z * 0.5 + 60))))
		many.set_instance_custom_data(k, Color(randf(), 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _shade(RAIN, {})
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

## The player as light instead of flesh.
func glow(who: Node3D) -> void:
	var mat := _shade(HOLO, {"color": Color("40ffe0"), "strength": 0.8})
	for m in who.find_children("*", "MeshInstance3D", true, false):
		_holo.append(m)
		m.material_overlay = mat

func _exit_tree() -> void:
	for m in _holo:
		if is_instance_valid(m):
			m.material_overlay = null
	if is_instance_valid(_panel):
		_panel.queue_free()

func make_env(from: Environment) -> void:
	env = from.duplicate()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("020a10")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7fe8e0")
	env.ambient_light_energy = 0.7
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.sdfgi_enabled = false
	env.ssao_enabled = false # there is nothing here for light to bounce off
	env.ssil_enabled = false
	env.ssr_enabled = false
	env.volumetric_fog_enabled = false
	env.fog_enabled = true
	env.fog_light_color = Color("021a22")
	env.fog_light_energy = 1.0
	env.fog_density = 0.011
	env.fog_height_density = 0.0
	env.fog_aerial_perspective = 0.0
	env.adjustment_saturation = 1.1

# ---------- nodes ----------
func is_open(id: String) -> bool:
	if id.begins_with("gate:"): # back is always open, on takes the Root
		return WireMap.after(district) != id.get_slice(":", 1) or main.st.cracked(district)
	return id == "exit" or main.st.wired(id, district) or (id == "vault" and district in run.loot)

## The Root listens only when the others are open.
func shut_out(id: String) -> bool:
	return behind(id) or (id == "root" and not map.nodes.keys().all(func(o): return o == "root" or is_open(o)))

func _name(id: String) -> String:
	if id == "exit":
		return "EXIT"
	return "TO " + WireMap.Districts.LIST[id.get_slice(":", 1)].n if id.begins_with("gate:") else map.nodes[id].n

func _paint_all() -> void:
	stations.clear()
	for id in nodes.keys().filter(func(o): return not o.begins_with("~")): # decoys paint themselves
		var n: Dictionary = nodes[id]
		var info: Dictionary = map.nodes.get(id, {"c": "5a6a9a"})
		var gate: bool = id.begins_with("gate:")
		var there: String = id.get_slice(":", 1)
		var c := OPEN if is_open(id) else (SHUT if shut_out(id) else Color(info.c))
		if id == "exit" or gate and is_open(id):
			c = DOOR
		for part in [n.gem, n.ring, n.beam] + ([n.hoop] if gate else []):
			part.material_override.set_shader_parameter("color", c)
		n.beam.material_override.set_shader_parameter("power", 0.12 if shut_out(id) else 0.32)
		n.label.text = _name(id)
		n.label.modulate = c.lerp(Color.WHITE, 0.35)
		if id == "exit":
			stations.append({"pos": SPOT + n.pos, "label": "Jack out" + (" with the data" if run.loot else ""), "picks": [], "wire": id})
		elif gate:
			stations.append({"pos": SPOT + n.pos, "label": ("Cross into " if is_open(id) else "Crack the Root to open the gate to ") + WireMap.title(there), "picks": [], "wire": id if is_open(id) else ""})
		elif behind(id):
			pass # nobody gets near it
		elif shut_out(id):
			stations.append({"pos": SPOT + n.pos, "label": "The Root is locked. Open the other nodes first", "picks": [], "wire": ""})
		elif not is_open(id):
			stations.append({"pos": SPOT + n.pos, "label": "Break into: " + _name(id).capitalize(), "picks": [], "wire": id})
	for id in zones:
		zones[id].node.visible = closed(id)
		for k in zones[id].gates.size(): # no words at a gate that lies behind another firewall
			zones[id].signs[k].visible = not zones.keys().any(func(o): return closed(o) and zones[o].rect.has_point(Vector2(zones[id].gates[k].x, zones[id].gates[k].z)))
		for g in zones[id].gates if closed(id) else []:
			stations.append({"pos": SPOT + g, "label": "Firewall: needs Tech %d, you have %d" % [map.zones[id].tech, int(main.st.s.sk.tech)], "picks": [], "wire": "#" + id})
	for w in wires:
		w.mat.set_shader_parameter("color", OPEN if w.ends.all(is_open) else Color("ff9a2a"))
	for t in twists:
		t.painted()
	_todo.text = goal()

func goal() -> String:
	var carrying: bool = not run.loot.is_empty()
	var next_gate := WireMap.after(district)
	var rest: Array = map.nodes.keys().filter(func(id): return not is_open(id))
	if carrying and rest.is_empty():
		return "All yours. Carry the data to the exit%s." % (", or on to " + WireMap.title(next_gate) if next_gate else "")
	if rest == ["root"]:
		return "The Root is listening. Break into it" + (", or leave with the data." if carrying else ".")
	if rest.is_empty():
		return "Nothing left to open today. %sack out at the exit." % ("Cross into %s, or j" % WireMap.title(next_gate) if next_gate else "J")
	if rest.all(shut_out): # as far as one gets with this much Tech
		var next := 99
		for id in rest:
			if behind(id):
				next = mini(next, WireMap.need(district, id))
		return "The next firewall needs Tech %d. %s" % [next, "Bring the data to the exit." if carrying else "Jack out at the exit."]
	return "%d of %d nodes open%s" % [map.nodes.size() - rest.size(), map.nodes.size(), "  ·  carrying data, bring it to the exit" if carrying else ""]

## E at a node.
func use(id: String) -> void:
	if over or id == "":
		main.audio.beep(150, 0.12, true)
		return
	if id.begins_with("#"):
		main.audio.beep(150, 0.12, true)
		main.ui.toast("The firewall needs Tech %d. %s" % [map.zones[id.substr(1)].tech, main.Venues.TRAIN])
		return
	if id.begins_with("~"):
		for t in twists:
			t.used(id)
		return
	if id == "exit":
		over = true
		main.surface(run.loot, false)
		return
	if id.begins_with("gate:"):
		over = true
		run.clocks[district] = left
		main.cross(district, id.get_slice(":", 1), run)
		return
	if not hunted:
		opened(id)
		return
	var lock := Lock.new(main)
	lock.title = _name(id).capitalize()
	lock.ends = "A miss costs %d seconds. The trace does not wait." % int(MISS)
	lock.rings = map.nodes[id].rings
	lock.missed = func(): left -= MISS
	lock.clock = func(): return "Trace in %d s" % maxi(0, ceili(left))
	lock.then = func(_misses): opened(id)
	main.ui.show_game(lock, true) # the lock on the table outside has explained it, and `explain` the rest

## What this is about, before the trace starts: it stands still while a menu is open.
func explain() -> void:
	if not hunted:
		return
	main.ui.instruct("Chromewire: %s" % WireMap.title(district), [
		["Goal", "Break into the nodes along the glowing wires. The Root listens once the others are open. Carry the data to the exit before they trace you."],
		["Controls", "Walk as in the streets. E breaks into a node, Space stops the spark in its lock, E at the exit takes you out."],
		["Time", "%d seconds. A missed gap costs %d, and a watcher that catches you %d. If they trace you, you lose the data and 20¢." % [ceili(left), int(MISS), int(BITE)]],
		["Mind", map.hint]])

func opened(id: String) -> void:
	var said: String = map.nodes[id].does
	if id == "vault":
		run.loot.append(district)
	else:
		said += main.st.open_wire(id, district, map.pay, map.keeps)
		if id == "root" and WireMap.after(district):
			said += " The gate to %s is open." % WireMap.title(WireMap.after(district))
	main.audio.beep(880, 0.3)
	main.ui.toast(said)
	_paint_all()
	main.after_action()

# ---------- per frame ----------
func update(dt: float, player: Node3D, _busy: Node3D = null) -> void:
	_t += dt
	_walls.set_shader_parameter("rise", clampf(_t / 1.8, 0.0, 1.0))
	_ground.set_shader_parameter("ring", _t * 55.0 if _t < 4.0 else -1.0)
	for id in nodes:
		var n: Dictionary = nodes[id]
		n.gem.rotation = Vector3(0.6, _t * (0.9 if is_open(id) else 0.5), 0.4)
		n.ring.scale = Vector3.ONE * (1.0 + 0.04 * sin(_t * 2.5))
	if over or player == null:
		return
	var locking: bool = main.ui.game != null
	if main.ui.sheet_open() and not locking: # time stops while a menu is open
		return
	_safe = maxf(_safe - dt, 1.5 if locking else -1.0) # a moment to look around after a lock
	for w in watchers:
		_patrol(w, dt)
		if not locking and _safe <= 0.0 and Vector2(w.node.position.x - player.position.x + SPOT.x, w.node.position.z - player.position.z + SPOT.z).length() < REACH:
			hurt(BITE, "A watcher saw you. The trace jumps %d seconds." % int(BITE))
	for t in twists:
		t.update(dt, player, locking)
	if not hunted:
		return
	left -= dt
	var danger := clampf(1.0 - left / 30.0, 0.0, 1.0)
	_ground.set_shader_parameter("alarm", danger * (0.7 + 0.3 * sin(_t * 6.0)))
	_meter.value = left
	_fill.bg_color = accent.lerp(Color("ff2f4f"), danger)
	_head.text = "TRACE  %d:%02d" % [int(maxf(left, 0.0)) / 60, int(maxf(left, 0.0)) % 60]
	if left < 10.0 and ceili(left) != _tick:
		_tick = ceili(left)
		main.audio.beep(660, 0.08)
	if left <= 0.0:
		over = true
		if locking:
			main.ui.game.over = true
		main.ui.close_sheet()
		main.surface([], true)

## Time off the trace, once; then nothing can hurt for a moment.
func hurt(seconds: float, words: String) -> void:
	if _safe > 0.0:
		return
	_safe = 2.5
	left -= seconds
	main.shake(0.5)
	main.audio.beep(110, 0.35, true)
	main.ui.toast(words)

func _patrol(w: Dictionary, dt: float) -> void:
	w.node.get_child(1).rotation = Vector3(_t * 2.0, _t * 1.3, 0)
	w.node.get_child(2).rotation = Vector3(-_t * 1.4, 0, _t * 1.9)
	if twists.any(func(t): return t.leads(w, dt)):
		return
	if w.wait > 0.0:
		w.wait -= dt
	else:
		w.along += w.way * dt * 6.5
		# they turn before they reach a node, so nobody is caught on the doorstep
		if w.along < 7.0 or w.along > w.long - 7.0:
			w.along = clampf(w.along, 7.0, w.long - 7.0)
			w.way = 1.0 if w.along < w.long * 0.5 else -1.0
			w.wait = 0.8
	w.node.position = _point(w.path, w.along)

func _hud() -> void:
	var ui = main.ui
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.hud.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.offset_top = 16
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 420
	_panel.add_child(v)
	var name_ = ui._label("CHROMEWIRE  ·  " + WireMap.Districts.LIST[district].n, 14, UI_DIM, v)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head = ui._label("Nobody is watching", 26, accent, v, ui.bold)
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meter = ProgressBar.new()
	_meter.show_percentage = false
	_meter.max_value = TRACE
	_meter.value = left
	_meter.custom_minimum_size.y = 8
	_meter.visible = hunted
	_fill = ui._box(accent, Color.TRANSPARENT, 4, 0)
	_meter.add_theme_stylebox_override("background", ui._box(Color("27215a"), Color.TRANSPARENT, 4, 0))
	_meter.add_theme_stylebox_override("fill", _fill)
	v.add_child(_meter)
	_todo = ui._label("", 16, Color("ece9ff"), v)
	_todo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

## The small map while the player is in here.
func draw_map(on: Control) -> void:
	var per := minf(on.size.x / size.x, on.size.y / size.z)
	var sees := func(p: Vector3) -> bool: return twists.all(func(t): return t.sees(p))
	var put := func(p: Vector3) -> Vector2: return Vector2(p.x, p.z) * per + on.size * 0.5
	for b in solids.filter(func(b): return sees.call(b.get_center() * Vector3(1, 0, 1))):
		on.draw_rect(Rect2(put.call(b.position), Vector2(b.size.x, b.size.z) * per), accent.darkened(0.45), false, 1.0)
	for id in zones:
		if closed(id):
			var r: Rect2 = zones[id].rect
			on.draw_rect(Rect2(put.call(Vector3(r.position.x, 0, r.position.y)), r.size * per), Color(0.62, 0.2, 0.9, 0.22))
	for w in wires:
		var pts := PackedVector2Array()
		for p in w.path if w.ends.all(func(id): return sees.call(nodes[id].pos)) else PackedVector3Array():
			pts.append(put.call(p))
		if pts.size() > 1:
			on.draw_polyline(pts, OPEN if w.ends.all(is_open) else Color("ff9a2a"), 1.5, true)
	var font := on.get_theme_default_font()
	for id in nodes:
		if not nodes[id].gem.visible and not id.begins_with("gate:") or id != "exit" and not sees.call(nodes[id].pos):
			continue
		var p: Vector2 = put.call(nodes[id].pos)
		var c: Color = nodes[id].gem.material_override.get_shader_parameter("color")
		on.draw_circle(p, 7.0, Color("0b0a1a"))
		on.draw_circle(p, 5.0, c)
		if c == SHUT: # no names yet, or the map is all words
			continue
		var words: String = nodes[id].label.text
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		on.draw_string(font, Vector2(clampf(p.x - wide * 0.5, 3, on.size.x - wide - 3), p.y - 10), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c.lerp(Color.WHITE, 0.5))
	for id in zones:
		if closed(id):
			var at: Vector2 = zones[id].rect.get_center()
			on.draw_string(font, put.call(Vector3(at.x, 0, at.y)) + Vector2(-30, 14), "TECH %d" % map.zones[id].tech, HORIZONTAL_ALIGNMENT_CENTER, 60, 12, Color("e0a8ff"))
	for t in twists:
		t.draw_map(on, put)
	for w in watchers.filter(func(w): return sees.call(w.node.position)):
		on.draw_circle(put.call(w.node.position), 3.5, Color("ff2440"))
	var me: Vector2 = put.call(main.player.position - SPOT)
	var a: float = -main.player.rotation.y
	on.draw_colored_polygon(PackedVector2Array([me + Vector2(0, 9).rotated(a), me + Vector2(6, -6).rotated(a), me + Vector2(-6, -6).rotated(a)]), Color.WHITE)
