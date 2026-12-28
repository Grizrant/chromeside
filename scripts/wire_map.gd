extends RefCounted
## What the Chromewire knows about the city above it: which part it covers, where its nodes are, and the buildings as
## bare boxes. Everything is taken from the finished city, so the two always agree. Used by wire.gd and by the table in the Data Den.

const City := preload("res://scripts/city.gd")
const Districts := preload("res://scripts/districts.gd")
const Business := preload("res://scripts/business.gd")

## The part of the city that is wired so far: the Slums, from x and z, with its size.
const AREA := Rect2(-184, 98, 166, 86)
const CELL := 2.0

## `n` name, `what` stands above it, `c` colour, `rings` how many rings its lock has, `does` what opening it gives.
const NODES := {
	"metro": {"n": "METRO GATE", "c": "ffb03a", "rings": 3, "does": "The gate at the Slums station waves you through: free rides from here."},
	"vend": {"n": "VENDING GRID", "c": "ffb03a", "rings": 3, "does": "Every vending machine in the Slums gives it away."},
	"vault": {"n": "PAWN LEDGER", "c": "ffb03a", "rings": 4, "does": "You have the data. Carry it back to the exit."},
	"root": {"n": "THE ROOT", "c": "ff3d8b", "rings": 5, "does": "The Slums are yours."},
}
const WIRES := [["exit", "metro"], ["exit", "vault"], ["metro", "vend"], ["metro", "root"], ["vend", "root"]]

## Parts of the area behind a firewall, in city coordinates like AREA: how much Tech opens each (what is on none of them is open to everyone),
## which node lies in it, and the firewall, from one end to the other. The firewalls run down the middle of streets.
## Tech starts at 1, 2 or 4 and grows by 0.6 with a night course and 0.4 with a netrun.
const ZONES := {
	"east": {"n": "East side", "tech": 2, "node": "vault", "rect": Rect2(-60, 98, 42, 42), "wall": [Vector2(-60, 98), Vector2(-60, 140)]},
	"south": {"n": "South side", "tech": 4, "node": "vend", "rect": Rect2(-140, 140, 122, 44), "wall": [Vector2(-140, 140), Vector2(-18, 140)]},
	"west": {"n": "West side", "tech": 6, "node": "root", "rect": Rect2(-184, 98, 44, 86), "wall": [Vector2(-140, 98), Vector2(-140, 184)]},
}

## The Tech that a node needs, or 0.
static func need(node: String) -> int:
	for z in ZONES.values():
		if z.node == node:
			return z.tech
	return 0

static func middle() -> Vector3:
	var m := AREA.get_center()
	return Vector3(m.x, 0, m.y)

## Where a node is in the city, on the street.
static func spot(city, id: String) -> Vector3:
	match id:
		"exit":
			return City.door("den")
		"metro":
			return Districts.metro("K")
		"vend":
			var best := Vector3.ZERO
			for v in city.vendors: # the machines furthest from the exit
				if Districts.of(v.pos) == "K" and AREA.grow(-4.0).has_point(Vector2(v.pos.x, v.pos.z)) and v.pos.distance_to(City.door("den")) > best.distance_to(City.door("den")) * float(best != Vector3.ZERO):
					best = v.pos
			return best
		"vault":
			return city.doors["-1_3_1"].pos
	return Districts.sight("K")

## Everything in the area that is a building, around the middle of it.
static func boxes(city) -> Array[AABB]:
	var all: Array[AABB] = []
	for b in city.solids:
		var c: Vector3 = b.get_center()
		if AREA.has_point(Vector2(c.x, c.z)) and b.size.y > 3.0 and b.size.x > 1.5 and b.size.z > 1.5:
			all.append(AABB(b.position - middle(), b.size))
	return all

## The boxes as one mesh for wire.gdshader.
static func mesh(list: Array[AABB]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in list.size():
		var b := list[k]
		var s := b.size
		var tint := Color(1, 1, 1, fposmod(k * 0.618, 1.0))
		var o := b.position
		for f in [[o, Vector3(s.x, 0, 0), Vector3(0, s.y, 0)], [o + Vector3(s.x, 0, 0), Vector3(0, 0, s.z), Vector3(0, s.y, 0)],
				[o + Vector3(s.x, 0, s.z), Vector3(-s.x, 0, 0), Vector3(0, s.y, 0)], [o + Vector3(0, 0, s.z), Vector3(0, 0, -s.z), Vector3(0, s.y, 0)],
				[o + Vector3(0, s.y, 0), Vector3(s.x, 0, 0), Vector3(0, 0, s.z)]]:
			var w: float = f[1].length()
			var h: float = f[2].length()
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_color(tint)
				st.set_uv(Vector2(c.x * w, c.y * h))
				st.set_uv2(Vector2(w, h))
				st.set_normal(Vector3.UP)
				st.add_vertex(f[0] + f[1] * c.x + f[2] * c.y)
	return st.commit()

## The way along the streets between two places in the area, for a wire. `list` are the boxes to go around.
static func path(grid: AStarGrid2D, from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := _open(grid, from)
	var b := _open(grid, to)
	var pts := PackedVector3Array([from])
	var ids := grid.get_id_path(a, b)
	for k in ids.size(): # only the corners
		if k == 0 or k == ids.size() - 1 or ids[k] - ids[k - 1] != ids[k + 1] - ids[k]:
			pts.append(Vector3(ids[k].x, 0, ids[k].y) * CELL)
	pts.append(to)
	return pts

static func _open(grid: AStarGrid2D, p: Vector3) -> Vector2i:
	var at := Vector2i(roundi(p.x / CELL), roundi(p.z / CELL))
	var best := at
	var closest := INF
	for x in range(-4, 5):
		for z in range(-4, 5):
			var q := at + Vector2i(x, z)
			if grid.is_in_boundsv(q) and not grid.is_point_solid(q) and Vector2(q - at).length() < closest:
				closest = Vector2(q - at).length()
				best = q
	return best

static func grid(list: Array[AABB]) -> AStarGrid2D:
	var g := AStarGrid2D.new()
	var half := Vector2i((AREA.size / CELL * 0.5).floor()) - Vector2i.ONE
	g.region = Rect2i(-half, half * 2 + Vector2i.ONE)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	for x in range(g.region.position.x, g.region.end.x):
		for z in range(g.region.position.y, g.region.end.y):
			var p := Vector3(x * CELL, 0.5, z * CELL)
			if list.any(func(b): return b.grow(1.6).has_point(p)):
				g.set_point_solid(Vector2i(x, z))
	return g
