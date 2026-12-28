extends RefCounted
## What the Chromewire knows about the city above it: which part it covers, where its nodes are, and the buildings as
## bare boxes. Everything is taken from the finished city, so the two always agree. Used by wire.gd and by the tables with a terminal.

const City := preload("res://scripts/city.gd")
const Districts := preload("res://scripts/districts.gd")
const Business := preload("res://scripts/business.gd")

const CELL := 2.0
## The districts that are wired so far, in the order of the chain: cracking the Root of one opens the gate to the next.
const CHAIN := ["K", "Q", "S", "G", "R", "L", "H", "C"]

## Everything about each of them, under its letter in districts.gd. To wire another one, add it here and to CHAIN.
##   room    the kind of room with its terminal, which wakes up once somebody has come through the wire; `door` its name in a sentence
##   area    the part of the city it covers, in city coordinates
##   c       the colour of its walls
##   twists  what is special about it (wire_twists.gd), and the settings of each under a key of its own; `hint` says it in one sentence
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
		"room": "den", "door": "the Data Den", "area": Rect2(-184, 98, 166, 86), "c": "22d8c8", "twists": [], "hint": "",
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
		"twists": ["cranes"], "hint": "Mind the cranes: they do not stop for anybody.",
		"cranes": [[Vector2(20, 103), Vector2(20, 135)], [Vector2(60, 101), Vector2(60, 134)], [Vector2(100, 103), Vector2(100, 136)], [Vector2(77, 179), Vector2(114, 179)]],
		"nodes": {
			"metro": {"n": "METRO GATE", "at": "metro", "c": "ffb03a", "rings": 3, "does": "The gate at the Docks station waves you through: free rides from here.", "menu": "Metro gate: free rides from the Docks until midnight"},
			"dispatch": {"n": "DISPATCH", "at": "door:3_3_1", "c": "ffb03a", "rings": 4, "does": "Dash Couriers has you down as a senior. Parcels pay 25% more.", "menu": "Dispatch: parcels from Dash Couriers pay 25% more until midnight"},
			"vault": {"n": "CARGO MANIFEST", "at": "door:e_1_4", "c": "ffb03a", "rings": 4, "does": "You have the manifest. Carry it to an exit.", "menu": "Cargo manifest"},
			"root": {"n": "THE ROOT", "at": Vector2(127, 179), "c": "ff3d8b", "rings": 5, "does": "The Docks are yours.", "menu": "The Root"},
		},
		"gates": {"K": Vector2(-14, 120), "S": Vector2(138, 101)},
		"wires": [["gate:K", "metro"], ["exit", "metro"], ["exit", "dispatch"], ["exit", "vault"], ["vault", "root"], ["dispatch", "gate:S"]], "watch": [2, 3], "more": [1, 4],
		"zones": {
			"quay": {"tech": 5, "nodes": ["vault", "root"], "rect": Rect2(-20, 140, 166, 44), "wall": [Vector2(-20, 140), Vector2(146, 140)]},
		},
		"data": 160, "pay": 600, "keeps": "Free metro rides and better paid parcels stay for good.",
		"owned": "The Root is yours. Metro rides from the Docks are free for good, parcels pay 25% more, and the watchers know your face.",
	},
	"S": {
		"room": "gym", "door": "Iron Grid Gym", "area": Rect2(98, -20, 86, 122), "c": "ff7a2a",
		"twists": ["flares"], "hint": "Watch the floor: it glows before it burns.",
		# from, to, how wide
		"flares": [[Vector2(140, 28), Vector2(140, 41), 10], [Vector2(102, 26), Vector2(102, 42), 8], [Vector2(101, 60), Vector2(121, 60), 13], [Vector2(160, 60), Vector2(180, 60), 13], [Vector2(178, 27), Vector2(178, 41), 9], [Vector2(102, -12), Vector2(102, 13), 8], [Vector2(145, 0), Vector2(155, 0), 8]],
		"nodes": {
			"metro": {"n": "METRO GATE", "at": "metro", "c": "ffb03a", "rings": 3, "does": "The gate at the Smelter station waves you through: free rides from here.", "menu": "Metro gate: free rides from the Smelter until midnight"},
			"gym": {"n": "MEMBERS LIST", "at": "door:4_1_2", "c": "ffb03a", "rings": 4, "does": "The Iron Grid has you down as a founder. Lifting and showers there cost nothing.", "menu": "Members list: the Iron Grid Gym is free until midnight"},
			"vault": {"n": "FURNACE LOG", "at": "door:3_0_3", "c": "ffb03a", "rings": 4, "does": "You have the log. Carry it to an exit.", "menu": "Furnace log"},
			"root": {"n": "THE ROOT", "at": Vector2(160, 0), "c": "ff3d8b", "rings": 5, "does": "The Smelter is yours.", "menu": "The Root"},
		},
		"gates": {"Q": Vector2(136, 98), "G": Vector2(104, -17)},
		"wires": [["gate:Q", "exit"], ["exit", "metro"], ["metro", "gym"], ["exit", "gym"], ["metro", "vault"], ["vault", "root"], ["gym", "root"], ["vault", "gate:G"]], "watch": [1, 4, 6], "more": [2, 5],
		"zones": {
			"works": {"tech": 6, "nodes": ["vault", "root"], "rect": Rect2(98, -20, 86, 40), "wall": [Vector2(98, 20), Vector2(184, 20)]},
		},
		"data": 190, "pay": 900, "keeps": "Free metro rides and a free gym stay for good.",
		"owned": "The Root is yours. Metro rides from the Smelter and the Iron Grid Gym are free for good, and the watchers know your face.",
	},
	"G": {
		"room": "hive", "door": "the Golden Hive", "area": Rect2(98, -184, 86, 146), "c": "4ae070",
		"twists": ["hedges"], "hint": "Whatever you walk through grows shut behind you.",
		# from wall to wall
		"hedges": [[Vector2(97, -118), Vector2(110, -118)], [Vector2(117, -112), Vector2(123, -112)], [Vector2(131, -124), Vector2(149, -124)], [Vector2(126, -148), Vector2(126, -132)], [Vector2(97, -80), Vector2(110, -80)], [Vector2(129, -86), Vector2(148, -86)], [Vector2(171, -116), Vector2(185, -116)], [Vector2(171, -75), Vector2(185, -75)], [Vector2(157, -68), Vector2(157, -51)]],
		"nodes": {
			"metro": {"n": "METRO GATE", "at": "metro", "c": "ffb03a", "rings": 3, "does": "The gate at the Greenbelt station waves you through: free rides from here.", "menu": "Metro gate: free rides from Greenbelt until midnight"},
			"vend": {"n": "VENDING GRID", "at": Vector2(115.5, -174), "c": "ffb03a", "rings": 4, "does": "Every vending machine in Greenbelt gives it away.", "menu": "Vending grid: free food and drinks in Greenbelt until midnight"},
			"vault": {"n": "SEED BANK", "at": "door:4_-4_1", "c": "ffb03a", "rings": 4, "does": "You have the seeds. Carry them to an exit.", "menu": "Seed bank"},
			"root": {"n": "THE ROOT", "at": Vector2(168, -62), "c": "ff3d8b", "rings": 5, "does": "Greenbelt is yours.", "menu": "The Root"},
		},
		"gates": {"S": Vector2(104, -42), "R": Vector2(178, -42)},
		"wires": [["gate:S", "metro"], ["exit", "vend"], ["exit", "metro"], ["exit", "vault"], ["metro", "root"], ["vault", "root"], ["root", "gate:R"]], "watch": [2, 3, 4], "more": [1, 5],
		"zones": {
			"fields": {"tech": 7, "nodes": ["vault", "root"], "rect": Rect2(143, -184, 41, 146), "wall": [Vector2(143, -184), Vector2(143, -38)]},
		},
		"data": 220, "pay": 1200, "keeps": "Free metro rides and free machines stay for good.",
		"owned": "The Root is yours. Metro rides from Greenbelt and its vending machines are free for good, and the watchers know your face.",
	},
	"R": {
		"room": "club", "door": "Afterglow", "area": Rect2(-184, -60, 86, 122), "c": "ff3d6e",
		"twists": ["decoys"], "hint": "Not every node here is real. The real ones hang on a wire.",
		# which node each pretends to be, and where
		"decoys": [["metro", Vector2(-140, -38)], ["metro", Vector2(-104, -40)], ["guest", Vector2(-104, 50)], ["guest", Vector2(-133, 24)], ["vault", Vector2(-178, -40)], ["vault", Vector2(-152, 22)], ["root", Vector2(-178, -14)], ["root", Vector2(-150, 40)]],
		"nodes": {
			"metro": {"n": "METRO GATE", "at": "metro", "c": "ffb03a", "rings": 3, "does": "The gate at the Red Light station waves you through: free rides from here.", "menu": "Metro gate: free rides from Red Light until midnight"},
			"guest": {"n": "GUEST LIST", "at": "door:-3_0_1", "c": "ffb03a", "rings": 4, "does": "Your name is on every list. Working the room at Afterglow costs nothing.", "menu": "Guest list: work the room at Afterglow for nothing until midnight"},
			"vault": {"n": "HOTEL REGISTER", "at": "door:-4_1_2", "c": "ffb03a", "rings": 4, "does": "You have the register. Carry it to an exit.", "menu": "Hotel register"},
			"root": {"n": "THE ROOT", "at": Vector2(-170, 20), "c": "ff3d8b", "rings": 5, "does": "Red Light is yours.", "menu": "The Root"},
		},
		"gates": {"G": Vector2(-101, 22), "L": Vector2(-128, -57)},
		"wires": [["gate:G", "exit"], ["exit", "metro"], ["metro", "guest"], ["exit", "guest"], ["exit", "vault"], ["metro", "root"], ["vault", "root"], ["metro", "gate:L"]], "watch": [1, 4, 5], "more": [3, 6],
		"zones": {
			"rooms": {"tech": 8, "nodes": ["vault", "root"], "rect": Rect2(-184, -60, 41, 122), "wall": [Vector2(-143, -60), Vector2(-143, 62)]},
		},
		"data": 250, "pay": 1500, "keeps": "Free metro rides and the guest list stay for good.",
		"owned": "The Root is yours. Metro rides from Red Light and working the room at Afterglow are free for good, and the watchers know your face.",
	},
	"L": {
		"room": "tea", "door": "the Paper Moon", "area": Rect2(-184, -184, 126, 126), "c": "ffa03a",
		"twists": ["night"], "hint": "It is dark down here. Walk up to a lantern to light it.",
		"lanterns": [Vector2(-118, -60), Vector2(-138, -88), Vector2(-102, -98), Vector2(-102, -138), Vector2(-84, -138), Vector2(-140, -118), Vector2(-102, -178), Vector2(-62, -112), Vector2(-160, -62), Vector2(-178, -86), Vector2(-178, -118), Vector2(-160, -140), Vector2(-178, -160), Vector2(-142, -180)],
		"nodes": {
			"metro": {"n": "METRO GATE", "at": "metro", "c": "ffb03a", "rings": 3, "does": "The gate at the Lantern Quarter station waves you through: free rides from here.", "menu": "Metro gate: free rides from the Lantern Quarter until midnight"},
			"kitchen": {"n": "ORDER BOOK", "at": Vector2(-80, -112), "c": "ffb03a", "rings": 4, "does": "Noodles 24/7 has you down as the owner's cousin. You eat for nothing.", "menu": "Order book: Noodles 24/7 feeds you for nothing until midnight"},
			"vault": {"n": "TEMPLE FUND", "at": "door:-4_-4_0", "c": "ffb03a", "rings": 4, "does": "You have the books. Carry them to an exit.", "menu": "Temple fund"},
			"root": {"n": "THE ROOT", "at": "sight", "c": "ff3d8b", "rings": 5, "does": "The Lantern Quarter is yours.", "menu": "The Root"},
		},
		"gates": {"R": Vector2(-128, -62), "H": Vector2(-62, -140)},
		"wires": [["gate:R", "metro"], ["exit", "metro"], ["exit", "kitchen"], ["metro", "kitchen"], ["exit", "vault"], ["metro", "root"], ["vault", "root"], ["exit", "gate:H"]], "watch": [1, 4, 5], "more": [3, 6],
		"zones": {
			"temples": {"tech": 9, "nodes": ["vault", "root"], "rect": Rect2(-184, -184, 43, 126), "wall": [Vector2(-141, -184), Vector2(-141, -58)]},
		},
		"data": 280, "pay": 1800, "keeps": "Free metro rides and free noodles stay for good.",
		"owned": "The Root is yours. Metro rides from the Lantern Quarter and meals at Noodles 24/7 are free for good, and the watchers know your face.",
	},
	"H": {
		"room": "corp", "door": "Helix Corp", "area": Rect2(-60, -184, 162, 86), "c": "9cd0ff",
		"twists": ["cameras", "hunters"], "hint": "Watchers and cameras see what lies in their light on the ground. Step out of it before they are sure: behind a wall, or behind their back.",
		# where, and which way it looks in the middle of its swing
		"cameras": [[Vector2(-24, -124), Vector2(-24, -140)], [Vector2(-10, -126), Vector2(6, -122)], [Vector2(20, -102), Vector2(6, -104)], [Vector2(26, -142), Vector2(40, -138)], [Vector2(60, -182), Vector2(46, -178)], [Vector2(100, -138), Vector2(86, -138)], [Vector2(82, -100), Vector2(70, -101)]],
		"nodes": {
			"metro": {"n": "METRO GATE", "at": "metro", "c": "ffb03a", "rings": 3, "does": "The gate at the Helix station waves you through: free rides from here.", "menu": "Metro gate: free rides from Helix Heights until midnight"},
			"shift": {"n": "TIME CLOCK", "at": "door:0_-4_2", "c": "ffb03a", "rings": 4, "does": "The clock at Helix counts every hour of yours one and a quarter times. Shifts pay 25% more.", "menu": "Time clock: a shift at Helix Corp pays 25% more until midnight"},
			"vault": {"n": "PERSONNEL FILES", "at": "door:2_-4_1", "c": "ffb03a", "rings": 4, "does": "You have the files. Carry them to an exit.", "menu": "Personnel files"},
			"root": {"n": "THE ROOT", "at": Vector2(80, -140), "c": "ff3d8b", "rings": 5, "does": "Helix Heights is yours.", "menu": "The Root"},
		},
		"gates": {"L": Vector2(-57, -140), "C": Vector2(60, -101)},
		"wires": [["gate:L", "exit"], ["exit", "metro"], ["exit", "shift"], ["metro", "shift"], ["shift", "vault"], ["metro", "root"], ["vault", "root"], ["root", "gate:C"]], "watch": [2, 4, 5], "more": [1, 6],
		"zones": {
			"towers": {"tech": 10, "nodes": ["vault", "root"], "rect": Rect2(20, -184, 82, 86), "wall": [Vector2(20, -184), Vector2(20, -98)]},
		},
		"data": 310, "pay": 2100, "keeps": "Free metro rides and better paid shifts stay for good.",
		"owned": "The Root is yours. Metro rides from Helix Heights are free, shifts at Helix pay 25% more for good, and the watchers know your face.",
	},
	"C": {
		"room": "ripper", "door": "the Ripperdoc", "area": Rect2(-62, -62, 124, 124), "c": "a58cff",
		"twists": ["cranes", "flares", "hedges", "decoys", "night", "cameras", "hunters"], "hint": "Everything you met on the way here is here as well.",
		"cranes": [[Vector2(-18, -8), Vector2(-18, 34)]],
		"flares": [[Vector2(22, 28), Vector2(22, 40), 10], [Vector2(-56, -20), Vector2(-32, -20), 10]],
		"hedges": [[Vector2(13, -44), Vector2(25, -44)], [Vector2(-63, 6), Vector2(-51.5, 6)], [Vector2(-27, 2), Vector2(-27, -2)], [Vector2(54, 6), Vector2(63, 6)]],
		"decoys": [["metro", Vector2(-24, -20)], ["files", Vector2(20, -20)], ["vault", Vector2(-57, 40)], ["root", Vector2(50, 40)]],
		"dark": Rect2(-62, -62, 44, 124), "lanterns": [Vector2(-57, -56), Vector2(-58, -8), Vector2(-34, -24), Vector2(-28, 18), Vector2(-57, 20), Vector2(-57, 56)],
		"cameras": [[Vector2(12, 8), Vector2(12, -6)], [Vector2(25, 52), Vector2(20, 42)]],
		"nodes": {
			"metro": {"n": "METRO GATE", "at": "metro", "c": "ffb03a", "rings": 3, "does": "The gate at the Plaza station waves you through: free rides from here.", "menu": "Metro gate: free rides from Chromeside Plaza until midnight"},
			"files": {"n": "PATIENT FILES", "at": "door:0_-1_0", "c": "ffb03a", "rings": 4, "does": "The Ripperdoc owes you a favour. Implants cost a quarter less.", "menu": "Patient files: implants cost 25% less until midnight"},
			"vault": {"n": "CITY BUDGET", "at": "door:-1_1_1", "c": "ffb03a", "rings": 5, "does": "You have the budget. Carry it to an exit.", "menu": "City budget"},
			"root": {"n": "THE ROOT", "at": Vector2(0, 20), "c": "ff3d8b", "rings": 6, "does": "Lumina Nova is yours, all of it.", "menu": "The Root"},
		},
		"gates": {"H": Vector2(10, -58)},
		"wires": [["gate:H", "files"], ["exit", "files"], ["exit", "metro"], ["files", "metro"], ["metro", "vault"], ["metro", "root"], ["vault", "root"]], "watch": [2, 4, 5], "more": [1, 6],
		"zones": {
			"square": {"tech": 10, "nodes": ["vault", "root"], "rect": Rect2(-62, 16, 124, 46), "wall": [Vector2(-62, 16), Vector2(62, 16)]},
		},
		"data": 400, "pay": 3000, "keeps": "Free metro rides and cheaper implants stay for good.",
		"owned": "The Root is yours. Metro rides from the Plaza are free, implants cost 25% less for good, and the watchers know your face.",
	},
}

## The district whose terminal stands in this kind of room, or "".
static func home(room: String) -> String:
	for d in CHAIN:
		if DISTRICTS[d].room == room:
			return d
	return ""

## Where the door of the room with its terminal is.
static func terminal(city, d: String) -> Vector3:
	var room: String = DISTRICTS[d].room
	return City.door(room) if City.PLACES.has(room) else city.doors[Business.LIST[room].door].pos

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
	var out := terminal(city, d)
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
