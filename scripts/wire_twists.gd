extends RefCounted
## What makes one district of the Chromewire different from the next. A district names its twist in wire_map.gd (`twist`);
## to add one, write a class here with the parts of Twist it needs and put it in `make`.

const M := preload("res://scripts/mesh_lib.gd")


class Twist:
	var wire # the district it belongs to, see wire.gd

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
			var m: Vector3 = wire.WireMap.middle(wire.district)
			var a := Vector3(line[0].x, 0, line[0].y) - m
			var b := Vector3(line[1].x, 0, line[1].y) - m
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
		var me: Vector3 = wire.main.player.position - wire.SPOT
		# whoever has been run into can still walk out of it
		return all.any(func(c): return _inside(c, p, r) and not _inside(c, me, r - 0.02))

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
			var me: Vector3 = player.position - wire.SPOT
			if busy or not _inside(c, me, 0.55):
				continue
			wire.hurt(COST, "A crane ran into you. The trace jumps %d seconds." % int(COST))
			# pushed along, unless there is a wall
			var to: Vector3 = me + c.way * signf((me - c.node.position).dot(c.way)) * PACE * 1.3 * dt
			if not wire.walled(wire.SPOT + to, 0.55):
				player.position = wire.SPOT + to

	func draw_map(on: Control, put: Callable) -> void:
		for c in all:
			on.draw_line(put.call(c.a), put.call(c.a + c.way * c.long), Color(HUE, 0.35), 1.0)
			on.draw_circle(put.call(c.node.position), 3.0, HUE)


static func make(what: String, wire) -> Twist:
	return {"cranes": Cranes}.get(what, Twist).new(wire)
