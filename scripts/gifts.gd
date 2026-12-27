extends RefCounted
## Boxes that change hands in the scenes: the courier's parcel, and presents in paper that unfolds by itself.

const M := preload("res://scripts/mesh_lib.gd")
const PAPER := Color("7a2fd0")
const RIBBON := Color("ff3d8b")
const WRAP := Vector3(0.36, 0.26, 0.36)

## Both hands go around a box: `half` is its half size, and its middle is where the node is.
static func _sized(n: Node3D, size: Vector3) -> Node3D:
	n.set_meta("half", size * 0.5)
	return n

## A closed block with its middle at `pos`. The ones in mesh_lib.gd stand on the ground and are open below.
static func _block(parent: Node3D, size: Vector3, r: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mesh := M.prism(M.outline(size.x, size.z, r, 3), size.y, true, minf(r, size.y) * 0.4, true)
	return M.add(parent, mesh, mat, pos - Vector3(0, size.y * 0.5, 0))

static func parcel() -> Node3D:
	var n := Node3D.new()
	var card := M.pbr(Color("a87848"), 0.8, 0.0)
	_block(n, Vector3(0.5, 0.34, 0.36), 0.03, card, Vector3.ZERO)
	_block(n, Vector3(0.51, 0.35, 0.06), 0.01, M.neon(Color("ff9a3d"), 0.9), Vector3.ZERO)
	_block(n, Vector3(0.15, 0.006, 0.1), 0.003, M.pbr(Color("e8e4da"), 0.6, 0.0), Vector3(0.14, 0.171, 0.1))
	for k in 5: # the bar code on the label
		_block(n, Vector3(0.008 + 0.006 * (k % 2), 0.003, 0.055), 0.001, M.pbr(Color("15151a"), 0.6, 0.0), Vector3(0.095 + k * 0.022, 0.175, 0.1))
	return _sized(n, Vector3(0.5, 0.34, 0.36))

## A present for one of the contacts. "Paper" holds the walls and the lid, "Inside" what they get.
static func wrapped(who: String) -> Node3D:
	var n := Node3D.new()
	var paper := M.pbr(PAPER, 0.3, 0.2)
	var band := M.neon(RIBBON, 1.2)
	var wrap := Node3D.new()
	wrap.name = "Paper"
	n.add_child(wrap)
	_block(wrap, Vector3(WRAP.x, 0.012, WRAP.z), 0.005, paper, Vector3(0, -WRAP.y * 0.5, 0))
	for k in 4: # hinged at the bottom
		var wall := Node3D.new()
		wall.name = "Wall%d" % k
		wall.rotation.y = k * PI * 0.5
		wrap.add_child(wall)
		wall.position = Basis(Vector3.UP, k * PI * 0.5) * Vector3(0, -WRAP.y * 0.5, WRAP.z * 0.5)
		_block(wall, Vector3(WRAP.x, WRAP.y, 0.012), 0.005, paper, Vector3(0, WRAP.y * 0.5, 0))
		_block(wall, Vector3(0.055, WRAP.y, 0.016), 0.004, band, Vector3(0, WRAP.y * 0.5, 0))
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position.y = WRAP.y * 0.5
	wrap.add_child(lid)
	_block(lid, Vector3(WRAP.x + 0.02, 0.05, WRAP.z + 0.02), 0.015, paper, Vector3.ZERO)
	_block(lid, Vector3(WRAP.x + 0.026, 0.054, 0.055), 0.01, band, Vector3.ZERO)
	_block(lid, Vector3(0.055, 0.054, WRAP.z + 0.026), 0.01, band, Vector3.ZERO)
	for side in [-1.0, 1.0]: # the bow
		var loop := M.add(lid, M.torus(0.028, 0.05), band, Vector3(side * 0.05, 0.055, 0))
		loop.rotation = Vector3(PI * 0.5, 0, side * 0.5)
		loop.scale = Vector3(1.25, 1.0, 0.8)
	M.add(lid, M.sphere(0.022), band, Vector3(0, 0.045, 0))
	var inside := present(who)
	inside.name = "Inside"
	inside.visible = false
	n.add_child(inside)
	return _sized(n, WRAP)

## Smart paper: the lid lifts off, the walls fold down and all of it folds itself away. t runs from 0 to 1.
static func unwrap(n: Node3D, t: float) -> void:
	var wrap: Node3D = n.get_node_or_null("Paper")
	if wrap == null:
		return
	var lid: Node3D = wrap.get_node("Lid")
	var up := smoothstep(0.0, 0.55, t)
	lid.position.y = WRAP.y * 0.5 + up * 0.42
	lid.rotation.y = up * 3.0
	lid.scale = Vector3.ONE * maxf(0.001, 1.0 - smoothstep(0.35, 0.7, t))
	for k in 4:
		var wall: Node3D = wrap.get_node("Wall%d" % k)
		wall.rotation.x = smoothstep(0.18 + k * 0.04, 0.55 + k * 0.04, t) * 1.75
		wall.scale = Vector3.ONE * maxf(0.001, 1.0 - smoothstep(0.62, 0.95, t))
	wrap.get_child(0).scale = Vector3(1, 1, 1) * maxf(0.001, 1.0 - smoothstep(0.75, 1.0, t))
	var inside: Node3D = n.get_node("Inside")
	inside.rotation.y = 0.8 * smoothstep(0.2, 1.0, t)
	inside.visible = t > 0.12
	inside.scale = Vector3.ONE * lerpf(0.6, 1.3, smoothstep(0.15, 0.7, t))
	inside.position.y = lerpf(-0.04, 0.0, smoothstep(0.3, 1.0, t))
	if t >= 1.0:
		wrap.queue_free()
		wrap.name = "Gone"
		_sized(n, Vector3(0.24, 0.24, 0.2))

## What is in it, in keeping with what they say when they get it.
static func present(who: String) -> Node3D:
	var n := Node3D.new()
	var steel := M.pbr(Color("c4c8d0"), 0.25, 0.9)
	var gold := M.pbr(Color("e0b050"), 0.22, 0.9)
	var white := M.pbr(Color("efeae0"), 0.5, 0.0)
	match who:
		"jinx": # hot sauce for the stall
			M.add(n, M.cylinder(0.055, 0.06, 0.18, 16), M.pbr(Color("d02a1c"), 0.15, 0.0), Vector3(0, 0, 0))
			M.add(n, M.cylinder(0.02, 0.05, 0.05, 16), M.pbr(Color("d02a1c"), 0.15, 0.0), Vector3(0, 0.115, 0))
			M.add(n, M.cylinder(0.024, 0.024, 0.04, 12), M.pbr(Color("2f8a3a"), 0.4, 0.0), Vector3(0, 0.155, 0))
			M.add(n, M.cylinder(0.0605, 0.0605, 0.075, 16), white, Vector3(0, -0.01, 0))
		"dex": # an old clock, which does not tick
			var ring := M.add(n, M.cylinder(0.1, 0.1, 0.05, 28), gold, Vector3(0, 0.02, 0))
			ring.rotation.x = PI * 0.5
			for side in [-1.0, 1.0]:
				var dial := M.add(n, M.cylinder(0.086, 0.086, 0.004, 28), white, Vector3(0, 0.02, side * 0.026))
				dial.rotation.x = PI * 0.5
				_block(n, Vector3(0.008, 0.06, 0.004), 0.002, M.pbr(Color("15151a"), 0.5, 0.0), Vector3(0, 0.045, side * 0.03))
				_block(n, Vector3(0.045, 0.008, 0.004), 0.002, M.pbr(Color("15151a"), 0.5, 0.0), Vector3(0.018, 0.02, side * 0.03))
				M.add(n, M.sphere(0.034), gold, Vector3(side * 0.06, 0.125, 0))
		"mara": # a clean mug
			M.add(n, M.cylinder(0.07, 0.062, 0.14, 20), white, Vector3(0, 0, 0))
			M.add(n, M.cylinder(0.0715, 0.0715, 0.025, 20), M.neon(Color("30d8a0"), 0.9), Vector3(0, 0.02, 0))
			var ear := M.add(n, M.torus(0.026, 0.042), white, Vector3(0.082, 0, 0))
			ear.rotation.x = PI * 0.5
		"nan": # a tin of biscuits instead of turnips
			M.add(n, M.cylinder(0.11, 0.11, 0.1, 28), M.pbr(Color("2a5a9a"), 0.3, 0.6), Vector3(0, -0.02, 0))
			M.add(n, M.cylinder(0.115, 0.115, 0.03, 28), gold, Vector3(0, 0.04, 0))
		"iris": # a fountain pen on its cushion
			_block(n, Vector3(0.22, 0.05, 0.12), 0.02, M.pbr(Color("20243a"), 0.7, 0.0), Vector3(0, -0.04, 0))
			var pen := M.add(n, M.capsule(0.014, 0.18), gold, Vector3(0, 0.0, 0))
			pen.rotation.z = PI * 0.5
		"linden": # seeds
			_block(n, Vector3(0.15, 0.2, 0.035), 0.015, M.pbr(Color("d8c49a"), 0.8, 0.0), Vector3(0, 0.02, 0))
			for k in 5:
				var leaf := M.add(n, M.sphere(0.024), M.pbr(Color("3f9a3a"), 0.5, 0.0), Vector3(cos(k * TAU / 5) * 0.032, 0.035 + sin(k * TAU / 5) * 0.032, 0.0))
				leaf.scale.z = 0.95
		"ada": # it has bolts
			M.add(n, M.cylinder(0.035, 0.035, 0.17, 16), steel, Vector3(0, -0.02, 0))
			M.add(n, M.cylinder(0.075, 0.075, 0.05, 6), steel, Vector3(0, 0.08, 0))
			M.add(n, M.cylinder(0.07, 0.07, 0.045, 6), gold, Vector3(0, -0.04, 0))
		"tomas": # dry socks
			for side in [-1.0, 1.0]:
				_block(n, Vector3(0.075, 0.18, 0.07), 0.03, M.pbr(Color("e08a2a"), 0.9, 0.0), Vector3(side * 0.045, 0.02, 0))
				_block(n, Vector3(0.077, 0.03, 0.072), 0.03, white, Vector3(side * 0.045, 0.085, 0))
				_block(n, Vector3(0.074, 0.07, 0.14), 0.03, M.pbr(Color("e08a2a"), 0.9, 0.0), Vector3(side * 0.045, -0.05, 0.04))
		"kaz": # a data shard
			_block(n, Vector3(0.13, 0.19, 0.03), 0.012, M.pbr(Color("1c2230"), 0.3, 0.6), Vector3.ZERO)
			for k in 3:
				_block(n, Vector3(0.09 - k * 0.02, 0.014, 0.034), 0.004, M.neon(Color("35f2e0"), 1.6), Vector3(-k * 0.01, 0.05 - k * 0.035, 0))
		"vee": # a mouth organ
			_block(n, Vector3(0.24, 0.035, 0.065), 0.008, M.pbr(Color("8a2a2a"), 0.5, 0.0), Vector3.ZERO)
			for side in [-1.0, 1.0]:
				_block(n, Vector3(0.25, 0.02, 0.07), 0.01, steel, Vector3(0, side * 0.026, 0))
		"bruno": # a flask for the night shift
			M.add(n, M.cylinder(0.055, 0.055, 0.2, 20), M.pbr(Color("234a3a"), 0.35, 0.5), Vector3(0, 0, 0))
			M.add(n, M.cylinder(0.045, 0.05, 0.055, 20), steel, Vector3(0, 0.125, 0))
		_: # a bowl of noodles that keeps for ever
			M.add(n, M.cylinder(0.11, 0.06, 0.09, 24), M.pbr(Color("b8322a"), 0.25, 0.0), Vector3(0, -0.03, 0))
			M.add(n, M.cylinder(0.1, 0.1, 0.01, 24), M.neon(Color("ffb050"), 0.8), Vector3(0, 0.016, 0))
	return n
