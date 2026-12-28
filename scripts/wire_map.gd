extends RefCounted
## What the Chromewire knows about the city above it: which part it covers, where its nodes are, and the buildings as
## bare boxes. Everything is taken from the finished city, so the two always agree. Used by wire.gd and by the tables with a terminal.

const City := preload("res://scripts/city.gd")
const Districts := preload("res://scripts/districts.gd")
const Business := preload("res://scripts/business.gd")

const CELL := 2.0
## The districts that are wired so far, in the order of the chain: cracking the Root of one opens the gate to the next.
const CHAIN := ["K", "Q"]

## Everything about each of them, under its letter in districts.gd. To wire another one, add it here and to CHAIN.
##   room    the kind of room with its terminal, which wakes up once somebody has come through the wire; `door` its name in a sentence
##   area    the part of the city it covers, in city coordinates; every district is as wide as the Slums
##   c       the colour of its walls
##   twist   what is special about it (wire_twists.gd), "" for nothing, and the settings of the twist
##   nodes   `at` where in the city (see spot), `rings` of its lock, `does` what opening it says, `menu` the line on the table. "vault" is the
##           data to carry out, "root" listens once all others are open; whoever cracks it keeps all the others open, except the vault.
##   gates   to its neighbours in the chain
##   wires   between nodes; the numbers of those with a watcher, and those that get one once the Root is cracked. Never a wire to a
##           gate: those may run through narrow lanes
##   zones   parts behind a firewall: `tech` opens them, `wall` from one end to the other, down the middle of streets.
##           Tech starts at 1, 2 or 4, ends at 10, and grows by 0.6 with a night course and 0.4 with a netrun.
##   data    what the vault pays, before Tech and implants; `pay` what the Root pays, once; `keeps` what stays for good
const DISTRICTS := {
	"K": {
		"room": "den", "door": "the Data Den", "area": Rect2(-184, 98, 166, 86), "c": "22d8c8", "twist": "",
		"nodes": {
			"metro": {"n": "METRO GATE", "at": "metro", "c": "ffb03a", "rings": 3, "does": "The gate at the Slums station waves you through: free rides from here.", "menu": "Metro gate: free rides from the Slums until midnight"},
			"vend": {"n": "VENDING GRID", "at": "vendor", "c": "ffb03a", "rings": 3, "does": "Every vending machine in the Slums gives it away.", "menu": "Vending grid: free food and drinks in the Slums until midnight"},
			"vault": {"n": "PAWN LEDGER", "at": "door:-1_3_1", "c": "ffb03a", "rings": 4, "does": "You have the data. Carry it to an exit.", "menu": "Pawn ledger"},
			"root": {"n": "THE ROOT", "at": "sight", "c": "ff3d8b", "rings": 5, "does": "The Slums are yours.", "menu": "The Root"},
		},
		"gates": {"Q": Vector2(-20.5, 135)},
		"wires": [["exit", "metro"], ["exit", "vault"], ["metro", "vend"], ["metro", "root"], ["vend", "root"], ["vault", "gate:Q"]], "watch": [1, 2, 4], "more": [0, 3],
		"zones": {
			"east": {"tech": 2, "nodes": ["vault"], "rect": Rect2(-60, 98, 42, 42), "wall": [Vector2(-60, 98), Vector2(-60, 140)]},
			"south": {"tech": 3, "nodes": ["vend"], "rect": Rect2(-140, 140, 122, 44), "wall": [Vector2(-140, 140), Vector2(-18, 140)]},
			"west": {"tech": 4, "nodes": ["root"], "rect": Rect2(-184, 98, 44, 86), "wall": [Vector2(-140, 98), Vector2(-140, 184)]},
		},
		"data": 110, "pay": 300, "keeps": "Metro and vending here stay free for good.",
		"owned": "The Root is yours. Metro rides from the Slums and its vending machines are free for good, and the watchers know your face.",
	},
	"Q": {
		"room": "courier", "door": "Dash Couriers", "area": Rect2(-20, 98, 166, 86), "c": "3a9cff",
		"twist": "cranes", "cranes": [[Vector2(20, 103), Vector2(20, 135)], [Vector2(60, 101), Vector2(60, 134)], [Vector2(100, 103), Vector2(100, 136)], [Vector2(77, 179), Vector2(114, 179)]],
		"nodes": {
			"metro": {"n": "METRO GATE", "at": "metro", "c": "ffb03a", "rings": 3, "does": "The gate at the Docks station waves you through: free rides from here.", "menu": "Metro gate: free rides from the Docks until midnight"},
			"dispatch": {"n": "DISPATCH", "at": "door:3_3_1", "c": "ffb03a", "rings": 4, "does": "Dash Couriers has you down as a senior. Parcels pay 25% more.", "menu": "Dispatch: parcels from Dash Couriers pay 25% more until midnight"},
			"vault": {"n": "CARGO MANIFEST", "at": "door:e_1_4", "c": "ffb03a", "rings": 4, "does": "You have the manifest. Carry it to an exit.", "menu": "Cargo manifest"},
			"root": {"n": "THE ROOT", "at": Vector2(127, 179), "c": "ff3d8b", "rings": 5, "does": "The Docks are yours.", "menu": "The Root"},
		},
		"gates": {"K": Vector2(-14, 120)},
		"wires": [["gate:K", "metro"], ["exit", "metro"], ["exit", "dispatch"], ["exit", "vault"], ["vault", "root"]], "watch": [2, 3], "more": [1, 4],
		"zones": {
			"quay": {"tech": 5, "nodes": ["vault", "root"], "rect": Rect2(-20, 140, 166, 44), "wall": [Vector2(-20, 140), Vector2(146, 140)]},
		},
		"data": 160, "pay": 600, "keeps": "Free metro rides and better paid parcels stay for good.",
		"owned": "The Root is yours. Metro rides from the Docks are free for good, parcels pay 25% more, and the watchers know your face.",
	},
}

## The district whose terminal stands in this kind of room, or "".
static func home(room: String) -> String:
	for d in CHAIN:
		if DISTRICTS[d].room == room:
			return d
	return ""

static func title(d: String) -> String:
	return Districts.LIST[d].n.capitalize()

## The next district of the chain, or "".
static func after(d: String) -> String:
	var k := CHAIN.find(d) + 1
	return CHAIN[k] if k < CHAIN.size() else ""

## The Tech that a node needs, or 0.
static func need(d: String, node: String) -> int:
	for z in DISTRICTS[d].zones.values():
		if node in z.nodes:
			return z.tech
	return 0

static func middle(d: String) -> Vector3:
	var m: Vector2 = DISTRICTS[d].area.get_center()
	return Vector3(m.x, 0, m.y)

## The exit, all nodes and the gates ("gate:Q") of a district.
static func places(d: String) -> Array:
	return ["exit"] + DISTRICTS[d].nodes.keys() + DISTRICTS[d].gates.keys().map(func(o): return "gate:" + o)

## Where a node is in the city, on the street. `at` is a place on the ground, "metro", "sight", "door:" and the id of a door, or
## "vendor" for the machines furthest from the exit. The exit is the door of the room with the terminal.
static func spot(city, d: String, id: String) -> Vector3:
	var out := City.door(DISTRICTS[d].room)
	if id == "exit":
		return out
	var at = DISTRICTS[d].gates[id.get_slice(":", 1)] if id.begins_with("gate:") else DISTRICTS[d].nodes[id].at
	if at is Vector2:
		return Vector3(at.x, 0, at.y)
	if at == "metro":
		return Districts.metro(d)
	if at == "sight":
		return Districts.sight(d)
	if at.begins_with("door:"):
		return city.doors[at.get_slice(":", 1)].pos
	var best := out
	for v in city.vendors:
		if Districts.of(v.pos) == d and DISTRICTS[d].area.grow(-4.0).has_point(Vector2(v.pos.x, v.pos.z)) and v.pos.distance_to(out) > best.distance_to(out):
			best = v.pos
	return best

## Everything in the area that is a building, around the middle of it.
static func boxes(city, d: String) -> Array[AABB]:
	var all: Array[AABB] = []
	for b in city.solids:
		var c: Vector3 = b.get_center()
		if DISTRICTS[d].area.has_point(Vector2(c.x, c.z)) and b.size.y > 3.0 and b.size.x > 1.5 and b.size.z > 1.5:
			all.append(AABB(b.position - middle(d), b.size))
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

## `margin` keeps the wires away from the walls. With 1.6 they stay out of the narrow lanes, where a watcher would leave no way past.
static func grid(list: Array[AABB], d: String, margin := 1.6) -> AStarGrid2D:
	var g := AStarGrid2D.new()
	var half := Vector2i((DISTRICTS[d].area.size / CELL * 0.5).floor()) - Vector2i.ONE
	g.region = Rect2i(-half, half * 2 + Vector2i.ONE)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	for x in range(g.region.position.x, g.region.end.x):
		for z in range(g.region.position.y, g.region.end.y):
			var p := Vector3(x * CELL, 0.5, z * CELL)
			if list.any(func(b): return b.grow(margin).has_point(p)):
				g.set_point_solid(Vector2i(x, z))
	return g
