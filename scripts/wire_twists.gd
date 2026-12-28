extends RefCounted
## What makes one district of the Chromewire different from the next. A district names its twists in wire_map.gd (`twists`);
## to add one, write a class here with the parts of Twist it needs and put it in `make`.

const M := preload("res://scripts/mesh_lib.gd")
const FLARE := preload("res://shaders/wire_flare.gdshader")


class Twist:
	var wire # the district it belongs to, see wire.gd
	var what := "" # its name in `make`

	func _init(w) -> void:
		wire = w
		build()

	func build() -> void:
		pass

	## Whether it stands in the way of somebody at `p`, seen from the middle of the district.
	func blocks(_p: Vector3, _r: float) -> bool:
		return false

	## Once a frame while time runs. `busy` is true while the player works on a lock.
	func update(_dt: float, _player: Node3D, _busy: bool) -> void:
		pass

	func draw_map(_on: Control, _put: Callable) -> void:
		pass

	## Called whenever the nodes were painted anew: the place to add things to press E at. Their `wire` starts with "~" and comes back in `used`.
	func painted() -> void:
		pass

	func used(_id: String) -> void:
		pass

	## True while it moves this watcher itself, instead of letting it follow its wire.
	func leads(_w: Dictionary, _dt: float) -> bool:
		return false

	## Whether the player can make out what is at `p`.
	func sees(_p: Vector3) -> bool:
		return true

	## A point on the city map, seen from the middle of the district.
	func at(p: Vector2) -> Vector3:
		return Vector3(p.x, 0, p.y) - wire.WireMap.middle(wire.district)

	func me() -> Vector3:
		return wire.main.player.position - wire.SPOT


## The Docks: cranes drag containers up and down the streets. One can stand behind a container, but not in front of it.
class Cranes extends Twist:
	const BOX := Vector3(6.4, 2.7, 2.6) # across the street, high, along it
	const HIGH := 17.0
	const PACE := 7.0
	const REST := 1.2 # seconds at either end
	const COST := 8.0
	const HUE := Color("ffd23a")
	var all: Array = [] # {node, a, b, way, long, along, dir, wait}

	func build() -> void:
		for line in wire.map.cranes:
			var a := at(line[0])
			var b := at(line[1])
			var way := (b - a).normalized()
			var side := way.cross(Vector3.UP)
			# where it runs: two lines on the ground and the rails above
			for s in [-1.0, 1.0]:
				var off: Vector3 = side * s * BOX.x * 0.5
				var out: Vector3 = way * BOX.z * 0.5
				var rail := PackedVector3Array([a + off - out, b + off + out])
				M.add(wire, wire._ribbon(rail, 0.16), wire._shade(wire.LINE, {"color": HUE * 0.8, "speed": 0.0}), Vector3(0, 0.05, 0), false)
				_beam(a + off - out, b + off + out)
			for end in [a - way * BOX.z * 0.5, b + way * BOX.z * 0.5]:
				_beam(end - side * BOX.x * 0.5, end + side * BOX.x * 0.5)
			var node := Node3D.new()
			wire.add_child(node)
			node.basis = Basis(side, Vector3.UP, side.cross(Vector3.UP))
			var skin: ShaderMaterial = wire._shade(wire.SKIN, {"color": HUE, "body": Color("241a02"), "width": 0.08, "power": 1.2})
			var boxes: Array[AABB] = [AABB(Vector3(-BOX.x * 0.5, 0.15, -BOX.z * 0.5), BOX), AABB(Vector3(-1.0, HIGH - 0.5, -0.8), Vector3(2.0, 0.9, 1.6))]
			for s in [-1.0, 1.0]: # the cables
				boxes.append(AABB(Vector3(s * 0.8 - 0.04, BOX.y, -0.04), Vector3(0.08, HIGH - BOX.y - 0.5, 0.08)))
			M.add(node, wire.WireMap.mesh(boxes), skin, Vector3.ZERO, false)
			var long := a.distance_to(b)
			all.append({"node": node, "a": a, "way": way, "side": side, "long": long, "along": long * randf_range(0.2, 0.8), "dir": 1.0 if randf() < 0.5 else -1.0, "wait": 0.0})
			_place(all[-1])

	func _beam(a: Vector3, b: Vector3) -> void:
		var node := M.add(wire, wire.WireMap.mesh([AABB(Vector3(-0.2, HIGH, 0), Vector3(0.4, 0.5, a.distance_to(b)))] as Array[AABB]), wire._shade(wire.SKIN, {"color": HUE * 0.7, "width": 0.05}), a, false)
		var z := (b - a).normalized()
		node.basis = Basis(Vector3.UP.cross(z), Vector3.UP, z)

	func _place(c: Dictionary) -> void:
		c.node.position = c.a + c.way * c.along

	func _inside(c: Dictionary, p: Vector3, r: float) -> bool:
		var d: Vector3 = p - c.node.position
		return absf(d.dot(c.side)) < BOX.x * 0.5 + r and absf(d.dot(c.way)) < BOX.z * 0.5 + r

	func blocks(p: Vector3, r: float) -> bool:
		var here := me()
		# whoever has been run into can still walk out of it
		return all.any(func(c): return _inside(c, p, r) and not _inside(c, here, r - 0.02))

	func update(dt: float, player: Node3D, busy: bool) -> void:
		for c in all:
			if c.wait > 0.0:
				c.wait -= dt
				continue
			c.along += c.dir * PACE * dt
			if c.along <= 0.0 or c.along >= c.long:
				c.along = clampf(c.along, 0.0, c.long)
				c.dir = -c.dir
				c.wait = REST
			_place(c)
			var here := me()
			if busy or not _inside(c, here, 0.55):
				continue
			wire.hurt(COST, "A crane ran into you. The trace jumps %d seconds." % int(COST))
			# pushed along, unless there is a wall
			var to: Vector3 = here + c.way * signf((here - c.node.position).dot(c.way)) * PACE * 1.3 * dt
			if not wire.walled(wire.SPOT + to, 0.55):
				player.position = wire.SPOT + to

	func draw_map(on: Control, put: Callable) -> void:
		for c in all:
			on.draw_line(put.call(c.a), put.call(c.a + c.way * c.long), Color(HUE, 0.35), 1.0)
			on.draw_circle(put.call(c.node.position), 3.0, HUE)


## The Smelter: lanes of the floor that flare up one field after the other. Each field glows first, then burns, then cools.
class Flares extends Twist:
	const FIELD := 5.0 # metres along the lane, and the cool floor between two of them
	const GAP := 3.5
	const PERIOD := 2.8
	const WARN := 0.8 # seconds
	const BURN := 1.0
	const STEP := 0.45 # how much later the next field burns
	const COST := 8.0
	const HUE := Color("ff6a14")
	var all: Array = [] # {at, way, side, wide, late, floor, flame}
	var _t := 0.0

	func build() -> void:
		for lane in wire.map.flares:
			var a := at(lane[0])
			var b := at(lane[1])
			var way := (b - a).normalized()
			var side := way.cross(Vector3.UP)
			var n := maxi(1, floori((a.distance_to(b) + GAP) / (FIELD + GAP)))
			var start := (a.distance_to(b) - n * (FIELD + GAP) + GAP + FIELD) * 0.5
			for k in n:
				var f := {"at": a + way * (start + k * (FIELD + GAP)), "way": way, "side": side, "wide": float(lane[2]), "late": k * STEP + all.size() * 0.11}
				var plane := PlaneMesh.new()
				plane.size = Vector2(f.wide, FIELD)
				f.floor = wire._shade(FLARE, {"color": HUE, "flat_": true})
				M.add(wire, plane, f.floor, f.at + Vector3(0, 0.06, 0), false).basis = Basis(side, Vector3.UP, side.cross(Vector3.UP))
				f.flame = wire._shade(FLARE, {"color": HUE, "power": 1.1})
				for e in 3: # sheets of flame across the lane
					var quad := QuadMesh.new()
					quad.size = Vector2(f.wide, 4.0)
					M.add(wire, quad, f.flame, f.at + way * (e - 1) * FIELD * 0.46 + Vector3(0, 2.0, 0), false).basis = Basis(side, Vector3.UP, side.cross(Vector3.UP))
				all.append(f)

	## 0 cold, up to 1 while it glows, 2 while it burns.
	func _heat(f: Dictionary) -> float:
		var t := fposmod(_t - f.late, PERIOD) - (PERIOD - WARN - BURN)
		return 0.0 if t < 0.0 else (t / WARN if t < WARN else 2.0)

	func _over(f: Dictionary, p: Vector3) -> bool:
		var d: Vector3 = p - f.at
		return absf(d.dot(f.side)) < f.wide * 0.5 and absf(d.dot(f.way)) < FIELD * 0.5

	func update(dt: float, _player: Node3D, busy: bool) -> void:
		_t += dt
		for f in all:
			var h := _heat(f)
			f.floor.set_shader_parameter("heat", h * 0.45 if h < 2.0 else 1.4)
			f.flame.set_shader_parameter("heat", 0.0 if h < 2.0 else 1.0)
			if h == 2.0 and not busy and _over(f, me()):
				wire.hurt(COST, "The floor flares up under you. The trace jumps %d seconds." % int(COST))

	func draw_map(on: Control, put: Callable) -> void:
		for f in all:
			var h := _heat(f)
			on.draw_line(put.call(f.at - f.side * f.wide * 0.5), put.call(f.at + f.side * f.wide * 0.5), Color(HUE, 0.25 + 0.35 * h), 3.0)


## Greenbelt: hedges that grow shut behind whoever walks through. They never cut the player off: everything that could be reached before can
## still be reached, if need be because the oldest hedge withers.
class Hedges extends Twist:
	const HUE := Color("5cff6a")
	const THICK := 0.7
	const FAR := 3.0 # how far past it the player is when it closes
	var all: Array = [] # {a, b, way, out, long, shut, from, node}
	var _grid: AStarGrid2D
	var _age: Array = [] # the closed ones, oldest first

	func build() -> void:
		_grid = wire.WireMap.grid(wire.solids, wire.district, 0.7)
		for line in wire.map.hedges:
			var a := at(line[0])
			var b := at(line[1])
			var h := {"a": a, "b": b, "way": (b - a).normalized(), "long": a.distance_to(b), "shut": false, "from": 0.0}
			h.out = h.way.cross(Vector3.UP)
			# sprouts show where one will grow
			var sprouts: Array[AABB] = []
			var stems: Array[AABB] = []
			for k in int(h.long / 0.8):
				var p := Vector3(0.4 + k * 0.8, 0, randf_range(-0.5, 0.5))
				sprouts.append(AABB(p, Vector3(0.12, randf_range(0.2, 0.5), 0.12)))
				var w := randf_range(0.7, 1.3)
				stems.append(AABB(p - Vector3(w * 0.5, 0, 0.4), Vector3(w, randf_range(2.6, 4.6), 0.8)))
			var turn := Basis(h.way, Vector3.UP, h.way.cross(Vector3.UP))
			M.add(wire, wire.WireMap.mesh(sprouts), wire._shade(wire.SKIN, {"color": HUE, "width": 0.05}), a, false).basis = turn
			h.node = M.add(wire, wire.WireMap.mesh(stems), wire._shade(wire.SKIN, {"color": HUE, "body": Color("04200a"), "width": 0.06}), a, false)
			h.node.basis = turn
			h.node.visible = false
			h.grown = 0.0
			all.append(h)

	func _near(h: Dictionary, p: Vector3, r: float) -> bool:
		var d: Vector3 = p - h.a
		return absf(d.dot(h.out)) < THICK + r and d.dot(h.way) > -r and d.dot(h.way) < h.long + r

	func blocks(p: Vector3, r: float) -> bool:
		var here := me()
		return all.any(func(h): return h.shut and _near(h, p, r) and not _near(h, here, r - 0.02))

	func update(dt: float, _player: Node3D, _busy: bool) -> void:
		var here := me()
		for h in all:
			h.grown = move_toward(h.grown, 1.0 if h.shut else 0.0, dt * 1.6)
			h.node.visible = h.grown > 0.0
			h.node.transform = Transform3D(Basis(h.way, Vector3.UP * maxf(h.grown, 0.01), h.way.cross(Vector3.UP)), h.a)
			if h.shut:
				continue
			var d: Vector3 = here - h.a
			var off := d.dot(h.out)
			if d.dot(h.way) < 0.0 or d.dot(h.way) > h.long:
				h.from = 0.0
			elif absf(off) <= FAR:
				h.from = h.from if h.from else signf(off)
			else:
				if h.from and signf(off) != h.from:
					grow(h)
				h.from = 0.0

	## Everything the player can walk to now.
	func _open() -> Array:
		var from: Vector2i = wire.WireMap._open(_grid, me())
		return wire.nodes.keys().filter(func(id): return _grid.get_id_path(from, wire.WireMap._open(_grid, wire.nodes[id].pos)).size() > 0)

	func _mark() -> void:
		var r: Rect2i = _grid.region
		for x in range(r.position.x, r.end.x):
			for z in range(r.position.y, r.end.y):
				var id := Vector2i(x, z)
				if _solid.has(id):
					continue
				var p: Vector3 = Vector3(x, 0, z) * wire.WireMap.CELL
				_grid.set_point_solid(id, all.any(func(h): return h.shut and _near(h, p, 0.75)) \
					or wire.zones.keys().any(func(z_): return wire.closed(z_) and wire.zones[z_].rect.has_point(Vector2(p.x, p.z))))

	var _solid := {} # the cells with a building on them

	func grow(h: Dictionary) -> void:
		if _solid.is_empty():
			var r: Rect2i = _grid.region
			for x in range(r.position.x, r.end.x):
				for z in range(r.position.y, r.end.y):
					if _grid.is_point_solid(Vector2i(x, z)):
						_solid[Vector2i(x, z)] = true
		_mark()
		var before := _open()
		h.shut = true
		_mark()
		if _open().size() < before.size():
			var old = null
			for o in _age: # let one wither that gives a way round
				o.shut = false
				_mark()
				if _open().size() >= before.size():
					old = o
					break
				o.shut = true
			if old == null:
				h.shut = false
				return
			_age.erase(old)
		_age.append(h)
		wire.main.audio.beep(200, 0.2)

	func draw_map(on: Control, put: Callable) -> void:
		for h in all:
			on.draw_line(put.call(h.a), put.call(h.b), HUE if h.shut else Color(HUE, 0.35), 3.0 if h.shut else 1.0)


## Red Light: nodes that only pretend. They carry the names of real ones, but no wire leads to them.
class Decoys extends Twist:
	const COST := 8.0
	var all := {} # id -> {of, pos}

	func build() -> void:
		var k := 0
		for d in wire.map.decoys:
			all["~%d" % k] = {"of": d[0], "pos": at(d[1])}
			wire._node("~%d" % k, at(d[1]), 1.5 if d[0] == "root" else 1.0)
			k += 1

	func painted() -> void:
		for id in all:
			var n: Dictionary = wire.nodes[id]
			var real: Dictionary = wire.nodes[all[id].of]
			var gone: bool = all[id].has("gone") or wire.is_open(all[id].of) # nobody falls for it any more
			for part in ["gem", "ring", "beam", "label"]:
				n[part].visible = not gone
			if gone:
				continue
			for part in ["gem", "ring", "beam"]:
				n[part].material_override.set_shader_parameter("color", real[part].material_override.get_shader_parameter("color"))
			n.beam.material_override.set_shader_parameter("power", real.beam.material_override.get_shader_parameter("power"))
			n.label.text = real.label.text
			n.label.modulate = real.label.modulate
			if wire.behind(all[id].of):
				continue
			if wire.shut_out(all[id].of):
				wire.stations.append({"pos": wire.SPOT + n.pos, "label": "The Root is locked. Open the other nodes first", "picks": [], "wire": ""})
			else:
				wire.stations.append({"pos": wire.SPOT + n.pos, "label": "Break into: " + wire._name(all[id].of).capitalize(), "picks": [], "wire": id})

	func used(id: String) -> void:
		if not all.has(id):
			return
		all[id].gone = true
		wire._safe = 0.0
		wire.hurt(COST, "A decoy: no wire leads to it. The trace jumps %d seconds." % int(COST))
		wire._paint_all()


## The Lantern Quarter: darkness, all over or only in `dark`. Lanterns light up when the player comes close, and stay lit.
class Night extends Twist:
	const HUE := Color("ffb050")
	const LIGHT := 26.0 # metres around a lit lantern
	const EYES := 15.0 # and around the player
	const TOUCH := 3.6
	const THICK := 0.13
	const CLEAR := 0.011 # as in make_env of wire.gd, like the next
	const AIR := Color("021a22")
	var all: Array = [] # {pos, lit, mat}
	var dark: Rect2

	func build() -> void:
		dark = wire.map.get("dark", wire.map.area.grow(200.0))
		for l in wire.map.lanterns:
			var p := at(l)
			var paper: ShaderMaterial = wire._shade(FLARE, {"color": HUE, "flat_": true, "heat": 0.3})
			var glow: ShaderMaterial = wire._shade(FLARE, {"color": HUE, "power": 0.9, "heat": 0.0})
			M.add(wire, wire.WireMap.mesh([AABB(Vector3(-0.05, 0, -0.05), Vector3(0.1, 2.6, 0.1))] as Array[AABB]), wire._shade(wire.SKIN, {"color": HUE * 0.6, "width": 0.02}), p, false)
			M.add(wire, M.cylinder(0.42, 0.42, 0.9, 16), paper, p + Vector3(0, 2.9, 0), false)
			for s in 2:
				var quad := QuadMesh.new()
				quad.size = Vector2(1.6, 9.0)
				M.add(wire, quad, glow, p + Vector3(0, 7.0, 0), false).rotation.y = s * PI / 2
			all.append({"pos": p, "lit": false, "paper": paper, "glow": glow})

	func _lit(p: Vector3, far: float) -> bool:
		return all.any(func(l): return l.lit and l.pos.distance_to(p) < far)

	func _in_dark(p: Vector3) -> bool:
		var m: Vector3 = wire.WireMap.middle(wire.district)
		return dark.has_point(Vector2(p.x + m.x, p.z + m.z))

	func sees(p: Vector3) -> bool:
		return not _in_dark(p) or p.distance_to(me()) < EYES or _lit(p, LIGHT)

	func update(dt: float, _player: Node3D, _busy: bool) -> void:
		var here := me()
		for l in all:
			if not l.lit and l.pos.distance_to(here) < TOUCH:
				l.lit = true
				l.paper.set_shader_parameter("heat", 1.6)
				l.glow.set_shader_parameter("heat", 1.0)
				wire.main.audio.beep(620, 0.2)
		if wire.env:
			var want := THICK if _in_dark(here) and not _lit(here, LIGHT * 0.8) else CLEAR
			wire.env.fog_density = lerpf(wire.env.fog_density, want, 1.0 - exp(-dt * 3.0))
			wire.env.fog_light_color = AIR.lerp(Color.BLACK, inverse_lerp(CLEAR, THICK, wire.env.fog_density))
		for id in wire.nodes: # a name in the dark would give the place away
			if id != "exit" and not id.begins_with("~"):
				wire.nodes[id].label.visible = sees(wire.nodes[id].pos)
		for z in wire.zones.values():
			for k in z.signs.size():
				z.signs[k].modulate.a = 1.0 if sees(z.gates[k]) else 0.0
				z.signs[k].outline_modulate.a = z.signs[k].modulate.a

	func draw_map(on: Control, put: Callable) -> void:
		for l in all:
			if l.lit or sees(l.pos):
				on.draw_circle(put.call(l.pos), 3.0, HUE if l.lit else Color(HUE, 0.4))


## Helix Heights: cameras that swing to and fro over the ground. Whoever they catch has the watchers coming, see Hunters.
class Cameras extends Twist:
	const FAR := 14.0
	const HALF := 0.42 # half of what it sees, in radians
	const SWING := 0.95
	const CALL := 45.0 # metres in which watchers hear it
	const NOTICE := 0.8 # seconds in its sight until it calls them
	const HUE := Color("ff5a3c")
	const CUTS := 90 # directions for which the way to the next wall is known
	var all: Array = [] # {pos, mid, late, turn, free, head, fan, mat, seen, doubt}
	var _t := 0.0

	func build() -> void:
		for c in wire.map.cameras:
			var p := at(c[0])
			var to := at(c[1]) - p
			var cam := {"pos": p, "mid": atan2(to.x, to.z), "late": all.size() * 1.7, "turn": 0.0, "seen": 0.0, "doubt": 0.0, "free": PackedFloat32Array()}
			for k in CUTS:
				var way := Vector3(sin(k * TAU / CUTS), 0, cos(k * TAU / CUTS))
				var far := 0.5
				while far < FAR and not wire.walled(wire.SPOT + p + way * far, 0.05):
					far += 0.5
				cam.free.append(far)
			M.add(wire, wire.WireMap.mesh([AABB(Vector3(-0.08, 0, -0.08), Vector3(0.16, 5.0, 0.16))] as Array[AABB]), wire._shade(wire.SKIN, {"color": HUE * 0.7, "width": 0.03}), p, false)
			cam.head = M.add(wire, wire.WireMap.mesh([AABB(Vector3(-0.3, -0.25, -0.4), Vector3(0.6, 0.5, 1.2))] as Array[AABB]), wire._shade(wire.SKIN, {"color": HUE, "width": 0.06}), p + Vector3(0, 5.2, 0), false)
			cam.mat = wire._shade(FLARE, {"color": HUE, "flat_": true, "heat": 0.25, "power": 0.55})
			cam.fan = ImmediateMesh.new()
			M.add(wire, cam.fan, cam.mat, p + Vector3(0, 0.08, 0), false).custom_aabb = AABB(Vector3(-FAR, -1, -FAR), Vector3(FAR * 2, 2, FAR * 2))
			all.append(cam)

	func _free(c: Dictionary, a: float) -> float:
		return c.free[posmod(roundi(a / TAU * CUTS), CUTS)]

	func spots(c: Dictionary, p: Vector3) -> bool:
		var d: Vector3 = p - c.pos
		var a := atan2(d.x, d.z)
		return absf(angle_difference(a, c.turn)) < HALF and Vector2(d.x, d.z).length() < _free(c, a)

	func update(dt: float, _player: Node3D, busy: bool) -> void:
		_t += dt
		for c in all:
			c.seen -= dt
			if c.seen < 3.0: # it stares for a moment
				c.turn = c.mid + sin(_t * 0.75 + c.late) * SWING
			c.head.rotation = Vector3(0.35, c.turn, 0)
			c.mat.set_shader_parameter("heat", 1.0 if c.seen > 0.0 else 0.25 + c.doubt / NOTICE * 0.6)
			c.fan.clear_surfaces()
			c.fan.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			for k in 12:
				var a: float = c.turn - HALF + HALF * 2.0 * k / 12.0
				var b: float = a + HALF * 2.0 / 12.0
				for v in [Vector3.ZERO, Vector3(sin(a), 0, cos(a)) * _free(c, a), Vector3(sin(b), 0, cos(b)) * _free(c, b)]:
					c.fan.surface_set_uv(Vector2(v.length() / FAR * 0.8, 0.0))
					c.fan.surface_add_vertex(v)
			c.fan.surface_end()
			if busy or c.seen > 0.0 or wire._safe > 0.0 or not spots(c, me()):
				c.doubt = maxf(0.0, c.doubt - dt)
				continue
			if c.doubt == 0.0:
				wire.main.audio.beep(620, 0.1)
			c.doubt += dt
			if c.doubt < NOTICE:
				continue
			c.doubt = 0.0
			c.seen = 5.0
			wire.main.audio.beep(980, 0.25, true)
			wire.main.ui.toast("A camera has you. The watchers are coming to this place: be gone before they get here.")
			for t in wire.twists.filter(func(t): return t is Hunters):
				for w in wire.watchers:
					if w.node.position.distance_to(c.pos) < CALL:
						t.call_to(w, me())

	func draw_map(on: Control, put: Callable) -> void:
		for c in all:
			var p: Vector2 = put.call(c.pos)
			on.draw_circle(p, 2.5, HUE)
			for s in [-HALF, HALF]:
				on.draw_line(p, put.call(c.pos + Vector3(sin(c.turn + s), 0, cos(c.turn + s)) * _free(c, c.turn + s)), Color(HUE, 0.6), 1.0)


## Watchers that leave their wire for a player. They see only what lies in the light before them, not behind themselves or through walls. Whoever
## stands in it has NOTICE seconds to step out; then they give chase, to where they saw the player last. That is faster than walking and slower than
## sprinting, and they give up soon after losing sight.
class Hunters extends Twist:
	const FAR := 13.0 # metres, and half of what they see in radians
	const HALF := 0.55
	const NOTICE := 1.3
	const PACE := 10.0
	const LONG := 8.0 # seconds a chase lasts at most
	const LOSE := 2.0 # and how long without seeing the player
	const CALM := 4.0 # how long they see nobody afterwards
	const TURN := 3.5 # radians in a second
	const RAYS := 14
	const RED := Color("ff2440")
	const HUE := Color("ff9a1e")
	const LIGHT := Color("ffd23a")
	var _grid: AStarGrid2D
	var _told := false

	func build() -> void:
		_grid = wire.WireMap.grid(wire.solids, wire.district, 0.9)
		for w in wire.watchers:
			w.merge({"face": 0.0, "last": w.node.position, "doubt": 0.0, "hunt": 0.0, "lost": 0.0, "calm": 0.0, "away": false, "goal": Vector3.ZERO})
			w.mat = wire._shade(FLARE, {"color": LIGHT, "flat_": true, "heat": 0.2, "power": 0.5})
			w.fan = ImmediateMesh.new()
			M.add(wire, w.fan, w.mat, Vector3(0, 0.09, 0), false).custom_aabb = AABB(-wire.size, wire.size * 2.0)
			w.sign = wire._words(Vector3(0, 4.2, 0), w.node)
			w.sign.font_size = 180

	## How far one can look from a place in a direction before a wall is in the way.
	func ray(from: Vector3, a: float) -> float:
		var way := Vector2(sin(a), cos(a))
		var free := FAR
		for b in wire.solids:
			if from.x + FAR < b.position.x or from.x - FAR > b.end.x or from.z + FAR < b.position.z or from.z - FAR > b.end.z:
				continue
			var enter := 0.0
			var leave := free
			for k in 2:
				var o: float = from.x if k == 0 else from.z
				var low: float = b.position.x if k == 0 else b.position.z
				var high: float = b.end.x if k == 0 else b.end.z
				if absf(way[k]) < 0.0001:
					if o < low or o > high:
						leave = -1.0
				else:
					var s := (low - o) / way[k]
					var t := (high - o) / way[k]
					enter = maxf(enter, minf(s, t))
					leave = minf(leave, maxf(s, t))
			if enter <= leave:
				free = enter
		return free

	func spots(w: Dictionary, p: Vector3) -> bool:
		var d := Vector2(p.x - w.node.position.x, p.z - w.node.position.z)
		var a := atan2(d.x, d.y)
		return d.length() < FAR and absf(angle_difference(a, w.face)) < HALF and d.length() < ray(w.node.position, a)

	## Sends a watcher to a place where the player was seen.
	func call_to(w: Dictionary, p: Vector3) -> void:
		w.hunt = LONG
		w.goal = p
		w.lost = -minf(w.node.position.distance_to(p) / PACE, LONG - LOSE) # so that it gets there
		w.doubt = 0.0

	## A step along the streets towards a place.
	func _go(w: Dictionary, to: Vector3, step: float, dt: float) -> void:
		w.think = w.get("think", 0.0) - dt
		if w.think <= 0.0 or not w.has("route") or w.route.is_empty():
			w.think = 0.35
			w.route = Array(wire.WireMap.path(_grid, w.node.position, to)).slice(1)
			if w.route.size() > 1: # not back to the middle of the cell it is in
				w.route.pop_front()
		while step > 0.0 and w.route.size():
			var d: float = w.node.position.distance_to(w.route[0])
			w.node.position = w.node.position.move_toward(w.route[0], step)
			step -= d
			if step >= 0.0:
				w.route.pop_front()

	func leads(w: Dictionary, dt: float) -> bool:
		var here := me()
		var moved: Vector3 = w.node.position - w.last
		w.last = w.node.position
		if moved.length() > 0.001:
			w.face = rotate_toward(w.face, atan2(moved.x, moved.z), TURN * dt)
		w.calm -= dt
		var still := false
		if wire._safe > 0.0 or wire.main.ui.game != null: # it has bitten, or the player is busy with a lock: enough for now
			w.doubt = 0.0
			if w.hunt > 0.0:
				w.hunt = 0.0
				w.calm = CALM
		var sees: bool = w.calm <= 0.0 and wire._safe <= 0.0 and wire.main.ui.game == null and spots(w, here)
		if w.hunt > 0.0:
			w.away = true
			w.hunt -= dt
			w.lost = 0.0 if sees else w.lost + dt
			if sees:
				w.goal = here
			if w.lost > LOSE:
				w.hunt = 0.0
			if w.hunt <= 0.0:
				w.calm = CALM
			if w.node.position.distance_to(w.goal) > 1.0:
				_go(w, w.goal, PACE * dt, dt)
			else: # nobody here: it looks about
				w.face += TURN * dt
		else:
			if sees:
				if w.doubt == 0.0:
					wire.main.audio.beep(420, 0.12)
					if not _told:
						_told = true
						wire.main.ui.toast("A watcher is looking at you. Step out of its light before it is sure.")
				w.doubt += dt
				still = true
				if w.doubt >= NOTICE:
					call_to(w, here)
					wire.main.audio.beep(760, 0.25, true)
			else:
				still = w.doubt > NOTICE * 0.4
				w.doubt = maxf(0.0, w.doubt - dt * 0.8)
			if w.away and not still: # back to its wire
				var post: Vector3 = wire._point(w.path, w.along)
				_go(w, post, 6.5 * dt, dt)
				w.away = w.node.position.distance_to(post) > 0.3
		_show(w)
		return w.away or still

	func _show(w: Dictionary) -> void:
		var sure := clampf(w.doubt / NOTICE, 0.0, 1.0)
		var on: bool = w.hunt > 0.0
		for k in 4:
			w.node.get_child(k).material_override.set_shader_parameter("color", HUE if on else RED)
		w.sign.text = "!" if on else ("?" if sure > 0.0 else "")
		w.sign.modulate = HUE if on else LIGHT
		w.mat.set_shader_parameter("color", RED if on else LIGHT.lerp(RED, sure))
		w.mat.set_shader_parameter("heat", 0.9 if on else 0.2 + sure * 0.6)
		w.mat.set_shader_parameter("power", 0.12 if w.calm > 0.0 and not on else 0.5)
		w.fan.clear_surfaces()
		w.fan.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var from: Vector3 = w.node.position
		var edge := []
		for k in RAYS + 1:
			var a: float = w.face - HALF + HALF * 2.0 * k / RAYS
			edge.append(Vector3(sin(a), 0, cos(a)) * ray(from, a))
		for k in RAYS:
			for v in [Vector3.ZERO, edge[k], edge[k + 1]]:
				w.fan.surface_set_uv(Vector2(v.length() / FAR * 0.8, 0.0))
				w.fan.surface_add_vertex(Vector3(from.x, 0, from.z) + v)
		w.fan.surface_end()

	func draw_map(on: Control, put: Callable) -> void:
		for w in wire.watchers:
			if w.calm > 0.0 or not wire.twists.all(func(t): return t.sees(w.node.position)):
				continue
			var p: Vector2 = put.call(w.node.position)
			for s in [-HALF, HALF]:
				on.draw_line(p, put.call(w.node.position + Vector3(sin(w.face + s), 0, cos(w.face + s)) * FAR), Color(HUE if w.hunt > 0.0 else LIGHT, 0.7), 1.0)


static func make(what: String, wire) -> Twist:
	var twist: Twist = {"cranes": Cranes, "flares": Flares, "hedges": Hedges, "decoys": Decoys, "night": Night, "cameras": Cameras, "hunters": Hunters}[what].new(wire)
	twist.what = what
	return twist
