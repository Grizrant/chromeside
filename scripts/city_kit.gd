extends RefCounted
## The parts the city is dressed with. Parts are collected first and then merged per city block.
## All weathered finishes share one material and all neon shares another (colour and finish travel
## with the vertices), so thousands of small props cost a few dozen draw calls.

const M = preload("res://scripts/mesh_lib.gd")
const WORN = preload("res://shaders/worn.gdshader")
const GLOWING = preload("res://shaders/glow.gdshader")
const SCREEN = preload("res://shaders/screen.gdshader")
const STEAM = preload("res://shaders/steam.gdshader")

## STRUCTURE is always drawn, DETAIL fades out at a distance, LITTER sooner. LITTER and GLOW cast no shadow.
enum {STRUCTURE, DETAIL, LITTER, GLOW}
const CELL := 40.0
const SOFT_UP_TO := 11.0
const REACH := {STRUCTURE: 0.0, DETAIL: 120.0, LITTER: 65.0, GLOW: 0.0}
## In the outer districts even walls and signs fade into the haze.
const FAR := 290.0

const SAD_SIGNS := ["PAWN", "HOTEL", "CLINIC", "LOANS", "BAR", "ORGANS", "PODS", "REPO", "CHROME", "SYNTH", "NOODLE", "DEBT", "CASH", "GENES"]
# Thai: food, pharmacy, open, massage, repairs, hotel, bar
const THAI_SIGNS := ["อาหาร", "ร้านยา", "เปิด", "นวด", "ซ่อม", "โรงแรม", "บาร์"]
const GRAFFITI := ["NO MORE RENT", "WAKE UP", "WHO OWNS YOU?", "EAT THE LANDLORD", "THEY LISTEN", "NO FUTURE", "UNPLUG", "STILL HUMAN"]
const POSTERS := ["MISSING", "OBEY", "CURFEW\n02:00", "SELL\nBLOOD", "VOTE\nHELIX", "PAY\nRENT", "REPORT\nTHEM"]

var signs: Array = SAD_SIGNS
var root: Node3D
var font: Font
var noise: Texture2D
var rng: RandomNumberGenerator
## Low obstacles: they stop people, not the camera.
var blockers: Array[AABB] = []
## Things above head height that only the camera must stay out of.
var overhead: Array[AABB] = []

var concrete: Dictionary
var dark: Dictionary
var steel: Dictionary
var rusty: Dictionary
var pipe: Dictionary
var tarp: Dictionary
var plastic: Dictionary
var card: Dictionary
var green: Dictionary
var yellow: Dictionary
var paper: Dictionary
var cable_mat: Dictionary
var glass: Dictionary
var _screens := []
var _ranged := {}
var _tools := {}
var _merged := {}
var _flat := {}
var _worn_mat := ShaderMaterial.new()
var _glow_mat := ShaderMaterial.new()
var _texts := {}
var _steam: Array[Transform3D] = []
var _unit := BoxMesh.new()
## Out in the city every box gets its edges broken, like something cast or bent rather than cut out of card. Rooms keep the plain ones.
var soft := false
var _soft_boxes := {}
var _blob := SphereMesh.new()

func _init(parent: Node3D, f: Font, n: Texture2D, r: RandomNumberGenerator) -> void:
	root = parent
	_blob.radius = 1.0
	_blob.height = 2.0
	_blob.radial_segments = 14
	_blob.rings = 7
	font = f
	noise = n
	rng = r
	_worn_mat.shader = WORN
	_worn_mat.set_shader_parameter("noise", noise)
	_glow_mat.shader = GLOWING
	concrete = worn(Color("55525a"), 0.85, 0.0, 0.12)
	dark = worn(Color("1c1c22"), 0.6, 0.3, 0.25)
	steel = worn(Color("6d707a"), 0.42, 0.75, 0.3)
	rusty = worn(Color("4c423e"), 0.7, 0.5, 0.75)
	pipe = worn(Color("5a5148"), 0.5, 0.6, 0.5)
	tarp = worn(Color("6b2a34"), 0.75, 0.0, 0.0)
	plastic = worn(Color("0e0e11"), 0.22, 0.0, 0.0)
	card = worn(Color("7a5b3c"), 0.9, 0.0, 0.0)
	green = worn(Color("2c4a40"), 0.55, 0.4, 0.55)
	yellow = worn(Color("b98a1e"), 0.6, 0.1, 0.35, true)
	paper = worn(Color("a39c88"), 0.95, 0.0, 0.05)
	cable_mat = worn(Color("08080a"), 0.6, 0.0, 0.0)
	glass = worn(Color("0a0f16"), 0.1, 0.7, 0.0)
	for i in 4:
		var m := ShaderMaterial.new()
		m.shader = SCREEN
		m.set_shader_parameter("mode", float(i))
		m.set_shader_parameter("color_a", [Color("ff2f4a"), Color("ff7a2a"), Color("ff3d8b"), Color("35d9e0")][i])
		m.set_shader_parameter("color_b", [Color("7a1030"), Color("a01a2a"), Color("4a2aa8"), Color("0f4a78")][i])
		m.set_shader_parameter("aspect", [0.62, 1.7, 1.7, 0.62][i])
		_screens.append(m)

## A weathered finish: colour, roughness, metalness, rust, and optional hazard stripes.
func worn(color: Color, rough: float, metal: float, rust: float, hazard := false) -> Dictionary:
	return {"color": color, "uv": Vector2(rough, metal), "uv2": Vector2(rust, 1.0 if hazard else 0.0), "mat": _worn_mat}

## The same finish or light, on something the wind can move.
func loose(look: Dictionary) -> Dictionary:
	var l := look.duplicate()
	l.uv2 = Vector2(look.uv2.x, 2.0)
	return l

## A light source of one colour. Energy goes up to 8.
func glow(color: Color, energy: float) -> Dictionary:
	return {"color": Color(color, energy / 8.0), "uv": Vector2.ZERO, "uv2": Vector2.ZERO, "mat": _glow_mat}

# ---------- collecting and merging ----------
## Indoors things rust less: `grime` 0 is spotless, 1 is about half as bad as the street.
func keep_dry(grime: float) -> void:
	for n in ["concrete", "dark", "steel", "rusty", "pipe", "tarp", "plastic", "card", "green", "yellow", "paper", "cable_mat", "glass"]:
		var look: Dictionary = get(n)
		look.uv2 = Vector2(look.uv2.x * grime * (0.9 if n == "rusty" else 0.4), look.uv2.y)

## `look` is a finish from worn() or glow(), or any Material.
func put(mesh: Mesh, look, xf: Transform3D, group := DETAIL) -> void:
	var size := CELL * 2.0 if group == GLOW else CELL
	var cell := Vector2i(roundi(xf.origin.x / size), roundi(xf.origin.z / size))
	if look is Material:
		var k := [look, cell, group]
		if not _tools.has(k):
			_tools[k] = SurfaceTool.new()
		_tools[k].append_from(mesh, 0, xf)
		return
	if not _flat.has(mesh):
		_flat[mesh] = _parts(mesh)
	_put_parts(_flat[mesh], look, xf, group)

## The same for something that is already [vertices, normals, indices].
func _put_parts(src: Array, look: Dictionary, xf: Transform3D, group: int) -> void:
	var size := CELL * 2.0 if group == GLOW else CELL
	var cell := Vector2i(roundi(xf.origin.x / size), roundi(xf.origin.z / size))
	var key := [look.mat, cell, group]
	if not _merged.has(key):
		_merged[key] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
	var to: Array = _merged[key]
	var first: int = to[0].size()
	var n: int = src[0].size()
	to[0].append_array(xf * src[0])
	var nb := xf.basis.inverse().transposed()
	to[1].append_array(Transform3D(nb, Vector3.ZERO) * src[1])
	var c := PackedColorArray()
	c.resize(n)
	c.fill(look.color)
	to[2].append_array(c)
	for i in 2:
		var u := PackedVector2Array()
		u.resize(n)
		u.fill(look.uv if i == 0 else look.uv2)
		to[3 + i].append_array(u)
	# corners are shared between triangles, which keeps rounded parts as light as the square ones were
	var from: PackedInt32Array = src[2]
	var ix: PackedInt32Array = to[5]
	var k := ix.size()
	ix.resize(k + from.size())
	for v in from:
		ix[k] = v + first
		k += 1
	to[5] = ix

func _parts(mesh: Mesh) -> Array:
	# reading a finished mesh fetches it back from the graphics card, which adds up over a city: see mesh_lib.gd
	var a: Array = mesh.get_meta("arrays") if mesh.has_meta("arrays") else mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty():
		return [v, n, a[Mesh.ARRAY_INDEX]]
	# loose triangles: find the corners they have in common
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var ix := PackedInt32Array()
	var seen := {}
	for i in v.size():
		var key := [v[i].snappedf(0.0005), n[i].snappedf(0.01)]
		if not seen.has(key):
			seen[key] = v2.size()
			v2.append(v[i])
			n2.append(n[i])
		ix.append(seen[key])
	return [v2, n2, ix]

## The corners of a box with broken edges: [vertices, normals, indices]. The normals stay those of the six sides,
## so light rolls over the edge although it is only one narrow strip.
static func soft_box(size: Vector3, c: float) -> Array:
	var h := size * 0.5
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ix := PackedInt32Array()
	for k in 8:
		var s := Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1)
		for axis in 3:
			var p := h - Vector3(c, c, c)
			p[axis] = h[axis]
			var out := Vector3.ZERO
			out[axis] = s[axis]
			v.append(p * s)
			n.append(out)
	var tri := func(a: int, b: int, d: int) -> void:
		var turned := (v[b] - v[a]).cross(v[d] - v[a]).dot(n[a] + n[b] + n[d]) > 0.0
		ix.append_array([a, d, b] if turned else [a, b, d])
	for axis in 3:
		var u := 1 << ((axis + 1) % 3)
		var w := 1 << ((axis + 2) % 3)
		for side in [0, 1 << axis]:
			tri.call(side * 3 + axis, (side | u) * 3 + axis, (side | w) * 3 + axis)
			tri.call((side | u | w) * 3 + axis, (side | u) * 3 + axis, (side | w) * 3 + axis)
		var o1 := (axis + 1) % 3 # the four edges that run along this axis
		var o2 := (axis + 2) % 3
		for corner in [0, u, w, u | w]:
			var far: int = corner | (1 << axis)
			tri.call(corner * 3 + o1, corner * 3 + o2, far * 3 + o1)
			tri.call(far * 3 + o2, corner * 3 + o2, far * 3 + o1)
	for k in 8:
		tri.call(k * 3, k * 3 + 1, k * 3 + 2)
	return [v, n, ix]

## A box given by its size, centred on `at`'s origin.
## Every box built while this is an array is noted here, for tests/rooms.gd.
static var noted = null

func box(size: Vector3, mat, at: Transform3D, group := DETAIL) -> void:
	if noted != null:
		noted.append([at * AABB(size * -0.5, size), mat, absf(at.basis.y.y) > 0.999 and maxf(absf(at.basis.x.x), absf(at.basis.x.z)) > 0.999])
	var thin := minf(size.x, minf(size.y, size.z))
	if soft and thin >= 0.09 and at.origin.y < SOFT_UP_TO and group < LITTER and not mat is Material: # only where one gets to see the edges
		var key := size.snappedf(0.01)
		if not _soft_boxes.has(key):
			_soft_boxes[key] = soft_box(size, clampf(thin * 0.24, 0.015, 0.11))
		_put_parts(_soft_boxes[key], mat, at, group)
		return
	put(_unit, mat, at.scaled_local(size), group)

## A round bar from a to b.
func bar(a: Vector3, b: Vector3, r: float, mat, group := DETAIL, seg := 0) -> void:
	if seg == 0:
		seg = 6 if r < 0.045 else 9
	var len_ := a.distance_to(b)
	if len_ < 0.001:
		return
	var y := (b - a) / len_
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).normalized()
	put(M.cylinder(1.0, 1.0, 1.0, seg), mat, Transform3D(Basis(x * r, b - a, x.cross(y) * r), (a + b) * 0.5), group)

func cable(a: Vector3, b: Vector3, sag: float, r := 0.025, moves := false) -> void:
	var m := loose(cable_mat) if moves else cable_mat
	var prev := a
	for i in range(1, 9):
		var t := i / 8.0
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		bar(prev, p, r, m, DETAIL, 4)
		prev = p

func text(s: String, height: float, mat, at: Transform3D, group := GLOW, depth := 0.05) -> void:
	var key := "%s|%.2f|%.2f" % [s, height, depth]
	if not _texts.has(key):
		var t := TextMesh.new()
		t.text = s
		t.font = font
		t.font_size = 32
		t.pixel_size = height / 32.0
		t.curve_step = 4.0
		t.depth = depth
		t.line_spacing = -6.0
		_texts[key] = t
	put(_texts[key], mat, at, group)

func flush() -> void:
	for key in _tools:
		_place(_tools[key].commit(), key[0], key[2])
	for key in _merged:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _merged[key][0]
		a[Mesh.ARRAY_NORMAL] = _merged[key][1]
		a[Mesh.ARRAY_COLOR] = _merged[key][2]
		a[Mesh.ARRAY_TEX_UV] = _merged[key][3]
		a[Mesh.ARRAY_TEX_UV2] = _merged[key][4]
		a[Mesh.ARRAY_INDEX] = _merged[key][5]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_place(mesh, key[0], key[2])
	_tools.clear()
	_merged.clear()
	_flat.clear()
	_soft_boxes.clear()
	_texts.clear()
	_flush_steam()

func _place(mesh: Mesh, mat: Material, group: int) -> void:
	var mi := M.add(root, mesh, mat, Vector3.ZERO, group == STRUCTURE or group == DETAIL)
	var box := mesh.get_aabb()
	if (group == STRUCTURE or group == GLOW) and maxf(absf(box.get_center().x), absf(box.get_center().z)) < 190.0 and box.end.y < 60.0:
		_ranged[mi] = FAR
		mi.visibility_range_end = FAR
	if group == DETAIL or group == LITTER:
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visibility_range_end = REACH[group]
		_ranged[mi] = REACH[group]
		mi.visibility_range_end_margin = 12.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

func _flush_steam() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.center_offset = Vector3(0, 0.5, 0)
	var sm := ShaderMaterial.new()
	sm.shader = STEAM
	sm.set_shader_parameter("noise", noise)
	for xf in _steam:
		var mi := M.add(root, q, sm, xf.origin, false)
		mi.scale = xf.basis.get_scale()
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.extra_cull_margin = 2.0
	_steam.clear()

func steam(at: Vector3, size: float) -> void:
	_steam.append(Transform3D(Basis().scaled(Vector3.ONE * size), at))

## Solid cores of buildings, so the engine can skip whatever stands behind them.
func hide_behind(centre: Vector3, size: Vector3) -> void:
	var o := OccluderInstance3D.new()
	var b := BoxOccluder3D.new()
	b.size = size - Vector3(1.2, 0.4, 1.2)
	o.occluder = b
	o.position = centre
	root.add_child(o)

## Graphics presets: how far small things are drawn.
func set_reach(quality: int) -> void:
	var f: float = [0.45, 0.7, 1.0, 1.5][quality]
	for mi in _ranged:
		mi.visibility_range_end = _ranged[mi] * f

func block(x: float, z: float, w: float, d: float, h: float) -> void:
	blockers.append(AABB(Vector3(x - w * 0.5, 0, z - d * 0.5), Vector3(w, h, d)))

static func at(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))

func pick(list: Array):
	return list[rng.randi_range(0, list.size() - 1)]

func chance(p: float) -> bool:
	return rng.randf() < p

# ---------- things that hang on walls ----------
# `wall` is a frame on the wall: x along it, y up, z out of it.
func ac_unit(wall: Transform3D) -> void:
	var m: Dictionary = steel if chance(0.6) else rusty
	box(Vector3(1.0, 0.7, 0.5), m, wall.translated_local(Vector3(0, 0, 0.32)))
	put(M.cylinder(0.29, 0.29, 0.05, 14), steel, wall * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.15, 0, 0.565)))
	put(M.cylinder(0.25, 0.25, 0.04, 12), dark, wall * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.15, 0, 0.575)))
	for s in [-0.35, 0.35]:
		box(Vector3(0.05, 0.05, 0.55), dark, wall.translated_local(Vector3(s, -0.38, 0.28)))

func balcony(wall: Transform3D, w: float) -> void:
	box(Vector3(w, 0.14, 1.1), concrete, wall.translated_local(Vector3(0, 0, 0.55)))
	var solid := chance(0.45)
	if solid:
		box(Vector3(w, 0.85, 0.05), pick([rusty, green, tarp, steel]), wall.translated_local(Vector3(0, 0.5, 1.07)))
	else:
		for k in 7:
			box(Vector3(0.03, 0.9, 0.03), dark, wall.translated_local(Vector3((k / 6.0 - 0.5) * (w - 0.06), 0.5, 1.07)))
	box(Vector3(w, 0.06, 0.06), steel, wall.translated_local(Vector3(0, 0.98, 1.07)))
	for s in [-0.5, 0.5]:
		box(Vector3(0.05, 0.05, 1.05), steel, wall.translated_local(Vector3(s * (w - 0.05), 0.98, 0.55)))
	var what := rng.randf()
	if what < 0.3: # washing
		box(Vector3(w, 0.02, 0.02), dark, wall.translated_local(Vector3(0, 1.95, 0.95)))
		for k in 3:
			var hh := rng.randf_range(0.5, 0.9)
			box(Vector3(0.4, hh, 0.02), loose(pick([tarp, paper, green, plastic])), wall.translated_local(Vector3((k - 1) * 0.5, 1.93 - hh * 0.5, 0.95)))
	elif what < 0.5:
		ac_unit(wall.translated_local(Vector3(0.2, 0.45, 0.1)))
	elif what < 0.65:
		box(Vector3(0.7, 0.6, 0.5), card, wall.translated_local(Vector3(-0.3, 0.37, 0.5)))

## Zig-zag steel stairs from the first floor to `top`.
func fire_escape(wall: Transform3D, top: float, storey: float) -> void:
	var y := 4.4
	var flip := 1.0
	while y < top:
		box(Vector3(3.4, 0.06, 1.0), rusty, wall.translated_local(Vector3(0, y, 0.6)))
		for h in [0.5, 1.0]:
			box(Vector3(3.4, 0.04, 0.04), rusty, wall.translated_local(Vector3(0, y + h, 1.08)))
		for s in [-1.68, -0.56, 0.56, 1.68]:
			box(Vector3(0.04, 1.0, 0.04), rusty, wall.translated_local(Vector3(s, y + 0.5, 1.08)))
		if y + storey < top:
			var p := wall * Vector3(-1.3 * flip, y, 0.55)
			var q := wall * Vector3(1.3 * flip, y + storey, 0.55)
			var dir := q - p
			var out := wall.basis.z.normalized()
			var b := Basis(dir.normalized(), out.cross(dir.normalized()), out)
			for s in [-0.3, 0.3]:
				box(Vector3(dir.length(), 0.14, 0.04), rusty, Transform3D(b, (p + q) * 0.5 + out * s))
			for k in range(1, 9):
				box(Vector3(0.26, 0.03, 0.6), rusty, Transform3D(wall.basis, p.lerp(q, k / 9.0)))
		y += storey
		flip = -flip
	box(Vector3(0.05, 2.0, 0.4), rusty, wall.translated_local(Vector3(1.4, 3.4, 0.8)))

func drainpipe(wall: Transform3D, h: float) -> void:
	bar(wall * Vector3(0, 0.2, 0.14), wall * Vector3(0, h, 0.14), 0.08, pipe)
	var y := 2.0
	while y < h:
		box(Vector3(0.24, 0.06, 0.2), dark, wall.translated_local(Vector3(0, y, 0.12)))
		y += 3.0

func awning(wall: Transform3D, w: float) -> void:
	cloth(wall * Transform3D(Basis.from_scale(Vector3(1, 1.25, 1.25)), Vector3(0, 3.3, 0.02)), w, pick([tarp, green, rusty, plastic]))
	for s in [-0.48, 0.48]:
		bar(wall * Vector3(s * w, 2.4, 0.05), wall * Vector3(s * w, 2.8, 1.2), 0.02, dark)
	bar(wall * Vector3(-0.5 * w, 2.82, 1.24), wall * Vector3(0.5 * w, 2.82, 1.24), 0.022, dark)

## Striped cloth that hangs out from `top` towards +z, one metre deep before scaling.
func cloth(top: Transform3D, w: float, look: Dictionary) -> void:
	var n := maxi(3, roundi(w / 0.5)) | 1
	var pale := look.duplicate()
	pale.color = look.color.lerp(Color("b8ae98"), 0.42)
	for k in n:
		put(M.scallop(snappedf(w / n, 0.01)), look if k % 2 == 0 else pale, top.translated_local(Vector3((k + 0.5 - n * 0.5) * w / n, 0, 0)), STRUCTURE)

## Sign that sticks out over the pavement, letters stacked or a short word laid flat.
func blade_sign(wall: Transform3D, y: float, color: Color, live := true) -> void:
	var s: String = pick(signs)
	var stacked := ""
	for c in s:
		stacked += c + "\n"
	stacked = stacked.strip_edges()
	var h := s.length() * 0.62 + 0.35
	var side := wall * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, y, 0.75))
	put(M.plate(0.99, h + 0.06, 0.2, 0.16, 0.04), dark, side.translated_local(Vector3(0, 0, -0.1)))
	var tube := glow(color, 1.9 if live else 0.12)
	for e in [-0.5, 0.5]:
		box(Vector3(0.04, h + 0.06, 0.24), tube, side.translated_local(Vector3(e, 0, 0)), GLOW)
	for e in [-0.3, 0.3]:
		box(Vector3(0.05, 0.05, 0.8), dark, wall.translated_local(Vector3(0, y + e * h, 0.35)))
	for turn in [0.0, PI]:
		text(stacked, 0.62, tube, side * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO).translated_local(Vector3(0, 0, 0.12)))

func thai_sign(wall: Transform3D, y: float, color: Color) -> void:
	put(M.plate(2.6, 1.02, 0.16, 0.18), dark, wall.translated_local(Vector3(0, y, 0.12)))
	var tube := glow(color, 1.9)
	text(pick(THAI_SIGNS), 0.6, tube, wall.translated_local(Vector3(0, y - 0.03, 0.31)))
	for e in [-0.46, 0.46]:
		box(Vector3(2.5, 0.03, 0.03), tube, wall.translated_local(Vector3(0, y + e, 0.29)), GLOW)

func graffiti(wall: Transform3D) -> void:
	var ink := worn(pick([Color("a3243f"), Color("b8b2a0"), Color("2f8f88")]), 0.9, 0.0, 0.0)
	text(pick(GRAFFITI), rng.randf_range(0.42, 0.62), ink, wall * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.07, 0.1)), Vector3(0, rng.randf_range(1.2, 1.9), 0.02)), LITTER, 0.012)

func posters(wall: Transform3D) -> void:
	var ink := worn(Color("201418"), 0.9, 0.0, 0.0)
	var red := worn(Color("8c1c26"), 0.9, 0.0, 0.0)
	var s: String = pick(POSTERS)
	for k in rng.randi_range(2, 4):
		var p := wall * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), Vector3((k - 1.5) * 0.78, 1.65 + rng.randf_range(-0.06, 0.06), 0.03))
		box(Vector3(0.7, 1.0, 0.012), paper, p, LITTER)
		text(s, 0.17, red if k % 2 else ink, p.translated_local(Vector3(0, 0.22, 0.012)), LITTER, 0.01)
		box(Vector3(0.44, 0.34, 0.01), ink, p.translated_local(Vector3(0, -0.22, 0.008)), LITTER)

func camera_(wall: Transform3D, y: float) -> void:
	bar(wall * Vector3(0, y, 0), wall * Vector3(0, y, 0.5), 0.03, steel)
	var head := wall * Transform3D(Basis.from_euler(Vector3(0.45, rng.randf_range(-0.7, 0.7), 0)), Vector3(0, y - 0.1, 0.6))
	put(M.capsule(0.09, 0.46), steel, head * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO))
	put(M.cylinder(0.075, 0.075, 0.03, 12), glass, head * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 0.225)))
	put(M.sphere(0.03), glow(Color("ff2030"), 5), head.translated_local(Vector3(0.05, 0.03, 0.23)), GLOW)

## An advertising wall. `mode` picks the picture (see screen.gdshader).
func screen(wall: Transform3D, w: float, h: float, mode: int, slogan := "") -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	box(Vector3(w + 0.4, h + 0.4, 0.3), dark, wall.translated_local(Vector3(0, 0, 0.35)), STRUCTURE)
	put(q, _screens[mode], wall.translated_local(Vector3(0, 0, 0.52)).scaled_local(Vector3(w, h, 1)), GLOW)
	for s in [-0.5, 0.5]:
		box(Vector3(0.12, h + 0.9, 0.12), steel, wall.translated_local(Vector3(s * (w + 0.5), 0, 0.5)))
	box(Vector3(w + 0.8, 0.08, 0.7), rusty, wall.translated_local(Vector3(0, -h * 0.5 - 0.4, 0.7)))
	if slogan:
		var longest := 1
		for line in slogan.split("\n"):
			longest = maxi(longest, line.length())
		var size := minf(w / (longest * 0.66), h * 0.24)
		text(slogan, size, glow(Color("fff0e6"), 1.7), wall.translated_local(Vector3(0, -h * 0.5 + size * 0.75 * slogan.split("\n").size(), 0.6)))

# ---------- roofs ----------
func roof(x: float, z: float, w: float, d: float, y: float, kind: int) -> void:
	var hw := w * 0.5 - 1.0
	var hd := d * 0.5 - 1.0
	for k in 3:
		var p := at(x + rng.randf_range(-hw, hw) * 0.7, y, z + rng.randf_range(-hd, hd) * 0.7, rng.randi_range(0, 1) * PI / 2)
		var s := Vector3(rng.randf_range(1.2, 2.4), rng.randf_range(0.8, 1.5), rng.randf_range(1.0, 1.6))
		box(s, steel if k else rusty, p.translated_local(Vector3(0, s.y * 0.5 + 0.2, 0)))
		put(M.cylinder(0.42, 0.42, 0.18, 14), dark, p.translated_local(Vector3(0, s.y + 0.28, 0)))
		box(Vector3(0.3, 0.3, 3.0), pipe, p.translated_local(Vector3(0.3, 0.35, 1.6)))
	if kind != 1 and chance(0.6): # water tank on legs
		var t := Vector3(x - hw * 0.5, y, z + hd * 0.4)
		put(M.cylinder(1.25, 1.25, 2.2, 16), rusty, at(t.x, y + 2.7, t.z))
		put(M.cylinder(0.1, 1.35, 0.7, 16), rusty, at(t.x, y + 4.15, t.z))
		for a in 4:
			var o := Vector3(cos(a * PI / 2 + 0.78), 0, sin(a * PI / 2 + 0.78)) * 1.1
			bar(t + o, t + o + Vector3(0, 1.8, 0), 0.07, dark)
		steam(t + Vector3(1.6, 0.6, 0), 4.0)
	else: # stair hut with a light left on
		var hut := at(x - hw * 0.45, y + 1.2, z + hd * 0.35)
		box(Vector3(2.6, 2.4, 2.2), concrete, hut)
		box(Vector3(0.9, 0.12, 0.05), glow(Color("ff9a4a"), 3), hut.translated_local(Vector3(0, 0.9, 1.12)), GLOW)
	# masts, a dish and the red lights that keep the traffic off
	var m := Vector3(x + hw * 0.7, y, z - hd * 0.6)
	var mh := rng.randf_range(5, 11)
	bar(m, m + Vector3(0, mh, 0), 0.07, steel)
	for k in 4:
		var arm := mh * (0.5 + k * 0.13)
		bar(m + Vector3(-0.7 + k * 0.12, arm, 0), m + Vector3(0.7 - k * 0.12, arm, 0), 0.025, steel)
	put(M.sphere(0.13), glow(Color("ff2030"), 7), at(m.x, y + mh, m.z), GLOW)
	for s in [Vector3(2.0, 0, 0), Vector3(-1.2, 0, 1.6)]:
		bar(m + s, m + Vector3(0, mh * 0.75, 0), 0.015, cable_mat, DETAIL, 4)
	put(M.sphere(0.8), steel, at(x + hw * 0.2, y + 1.3, z + hd * 0.75) * Transform3D(Basis.from_euler(Vector3(-0.9, rng.randf() * TAU, 0)).scaled_local(Vector3(1, 1, 0.25)), Vector3.ZERO))
	bar(Vector3(x + hw * 0.2, y, z + hd * 0.75), Vector3(x + hw * 0.2, y + 1.2, z + hd * 0.75), 0.06, dark)

## Letters on a scaffold at the edge of a roof.
func roof_sign(wall: Transform3D, y: float, s: String, color: Color, height := 2.4) -> void:
	var w := s.length() * height * 0.68
	for k in 5:
		var lx := (k / 4.0 - 0.5) * w
		bar(wall * Vector3(lx, y, -0.4), wall * Vector3(lx, y + height + 1.3, -0.4), 0.05, rusty, STRUCTURE)
		bar(wall * Vector3(lx, y, -1.8), wall * Vector3(lx, y + height, -0.4), 0.04, rusty)
	for yy in [1.0, height + 1.1]:
		bar(wall * Vector3(-w * 0.52, y + yy, -0.4), wall * Vector3(w * 0.52, y + yy, -0.4), 0.05, rusty)
	text(s, height, glow(color, 2.4), wall.translated_local(Vector3(0, y + height * 0.5 + 1.0, -0.2)), GLOW, 0.2)

# ---------- things that stand on the ground ----------
func bags(x: float, z: float, n: int) -> void:
	for i in n:
		var r := rng.randf_range(0.26, 0.42)
		var a := rng.randf() * TAU
		var o := rng.randf_range(0.0, 0.32 * sqrt(n))
		var up := 0.2 + r * 0.6 + (0.38 if i > n * 0.6 and o < 0.45 else 0.0)
		var p := Vector3(x + cos(a) * o, up, z + sin(a) * o)
		put(_blob, plastic, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), a, 0.2)).scaled_local(Vector3(r, r * 0.78, r * 0.9)), p), LITTER)
		put(M.cylinder(0.09, 0.03, 0.16, 6), plastic, at(p.x, p.y + r * 0.8, p.z), LITTER)

func boxes(x: float, z: float, n: int) -> void:
	for i in n:
		var s := Vector3(rng.randf_range(0.4, 0.75), rng.randf_range(0.3, 0.55), rng.randf_range(0.4, 0.65))
		var lift := 0.2 if i < 2 else 0.68
		box(s, card, at(x + rng.randf_range(-0.45, 0.45), lift + s.y * 0.5, z + rng.randf_range(-0.4, 0.4), rng.randf_range(-0.5, 0.5)), LITTER)

func litter(x: float, z: float, spread: float, n: int, y := 0.21) -> void:
	for i in n:
		var p := at(x + rng.randf_range(-spread, spread), y, z + rng.randf_range(-spread, spread), rng.randf() * TAU)
		if chance(0.65):
			box(Vector3(rng.randf_range(0.15, 0.4), 0.012, rng.randf_range(0.12, 0.3)), paper if chance(0.6) else card, p, LITTER)
		else:
			put(M.cylinder(0.045, 0.045, 0.16, 8), pick([steel, green, tarp]), p * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.045, 0)), LITTER)

func dumpster(x: float, z: float, yaw: float) -> void:
	var p := at(x, 0.2, z, yaw)
	var m: Dictionary = pick([green, rusty, tarp])
	put(M.rounded_box(2.0, 1.06, 1.1, 0.16, 0.03), m, p.translated_local(Vector3(0, 0.14, 0)))
	put(M.rounded_box(2.12, 0.11, 1.22, 0.2, 0.045), m, p.translated_local(Vector3(0, 1.14, 0)))
	for s in [-0.5, 0.5]:
		put(M.rounded_box(0.98, 0.09, 1.2, 0.14, 0.036), plastic, p * Transform3D(Basis(Vector3.RIGHT, -0.25 if s > 0 else 0.0), Vector3(s, 1.25 if s < 0 else 1.38, 0)))
		for f in [-0.4, 0.4]:
			put(M.cylinder(0.09, 0.09, 0.07, 14), dark, p * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 1.6, 0.09, f)))
	for k in 5:
		bar(p * Vector3(-0.8 + k * 0.4, 0.24, 0.55), p * Vector3(-0.8 + k * 0.4, 1.12, 0.55), 0.035, m)
	var turned := absf(sin(yaw)) > 0.5
	block(x, z, 1.2 if turned else 2.1, 2.1 if turned else 1.2, 1.5)

func barrels(x: float, z: float, n: int) -> void:
	for i in n:
		var p := Vector3(x + (i % 2) * 0.68, 0.2, z + floorf(i / 2.0) * 0.66)
		var m: Dictionary = pick([rusty, yellow, green])
		put(M.cylinder(0.29, 0.29, 0.92, 14), m, at(p.x, 0.66, p.z))
		for y in [0.32, 0.66, 1.1]:
			put(M.cylinder(0.31, 0.31, 0.04, 14), dark, at(p.x, y, p.z))
	block(x + 0.34, z + 0.33 * floorf((n - 1) / 2.0), 1.3, 0.66 * ceilf(n / 2.0), 1.2)

## Jersey barrier with hazard stripes and a warning lamp.
func barrier(x: float, z: float, yaw: float) -> void:
	var p := at(x, 0.0, z, yaw)
	# the profile of the real thing, poured in one piece with rounded shoulders
	var cut := [Vector2(-0.3, 0.02), Vector2(-0.3, 0.2), Vector2(-0.285, 0.24), Vector2(-0.17, 0.42), Vector2(-0.145, 0.5), Vector2(-0.115, 0.92), Vector2(-0.1, 0.98), Vector2(-0.06, 1.02), Vector2(0.0, 1.03)]
	for side in [0.0, PI]:
		put(M.swept(PackedVector2Array([Vector2(-1.2, 0), Vector2(1.2, 0)]), PackedVector2Array([Vector2.DOWN, Vector2.DOWN]), cut), concrete, p * Transform3D(Basis(Vector3.UP, side), Vector3.ZERO))
	for e in [-1.0, 1.0]:
		put(M.plate(0.27, 0.9, 0.08, 0.1), concrete, p * Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3(e * 1.14, 0.55, 0)))
		put(M.plate(0.58, 0.24, 0.08, 0.06), concrete, p * Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3(e * 1.14, 0.14, 0)))
	for side in [0.0, PI]:
		put(M.plate(2.2, 0.2, 0.03, 0.09, 0.01), yellow, p * Transform3D(Basis(Vector3.UP, side), Vector3(0, 0.74, 0.115)))
	put(M.turned([Vector2(0.07, 1.0), Vector2(0.07, 1.06), Vector2(0.03, 1.08)], 10), dark, p.translated_local(Vector3(1.0, 0, 0)))
	put(M.sphere(0.08), glow(Color("ff7a1a"), 5), p.translated_local(Vector3(1.0, 1.13, 0)), GLOW)
	var turned := absf(sin(yaw)) > 0.5
	block(x, z, 0.6 if turned else 2.4, 2.4 if turned else 0.6, 1.0)

func cabinet(x: float, z: float, yaw: float, color: Color) -> void:
	var p := at(x, 0.2, z, yaw)
	var skin: Dictionary = pick([steel, green, rusty])
	put(M.rounded_box(1.0, 1.44, 0.5, 0.09, 0.02), skin, p)
	put(M.rounded_box(1.1, 0.12, 0.6, 0.12, 0.05), skin, p.translated_local(Vector3(0, 1.42, 0)))
	put(M.plate(0.44, 1.2, 0.03, 0.06, 0.01), dark, p.translated_local(Vector3(-0.24, 0.78, 0.245)))
	bar(p * Vector3(-0.08, 0.7, 0.3), p * Vector3(-0.08, 0.9, 0.3), 0.018, steel, LITTER)
	box(Vector3(0.3, 0.2, 0.03), glow(color, 1.6), p.translated_local(Vector3(0.26, 1.15, 0.26)), GLOW)
	for k in 5:
		box(Vector3(0.36, 0.03, 0.03), dark, p.translated_local(Vector3(0.26, 0.3 + k * 0.09, 0.26)), LITTER)
	for k in 3:
		bar(p * Vector3(-0.3 + k * 0.2, 1.5, -0.1), p * Vector3(-0.3 + k * 0.2, 2.6, -0.24), 0.03, cable_mat, LITTER, 5)
	block(x, z, 1.0, 1.0, 1.7)

## Street kitchen: counter, stools, tarp roof, strip light, steam.
func stall(x: float, z: float, yaw: float, color: Color) -> void:
	var p := at(x, 0.2, z, yaw)
	put(M.rounded_box(2.6, 1.0, 0.7, 0.16, 0.04), rusty, p.translated_local(Vector3(0, 0, 0.5)))
	put(M.rounded_box(2.84, 0.08, 0.94, 0.22, 0.03), steel, p.translated_local(Vector3(0, 0.99, 0.55)))
	box(Vector3(2.6, 1.9, 0.08), dark, p.translated_local(Vector3(0, 0.95, -0.85)))
	for sx in [-1.32, 1.32]:
		for sz in [-0.85, 0.95]:
			bar(p * Vector3(sx, 0, sz), p * Vector3(sx, 2.5 if sz < 0 else 2.25, sz), 0.035, steel)
	cloth(p * Transform3D(Basis.from_scale(Vector3(1, 1.0, 2.5)), Vector3(0, 2.62, -1.15)), 3.1, pick([tarp, green]))
	box(Vector3(2.4, 0.06, 0.08), glow(Color("ffc890"), 4), p.translated_local(Vector3(0, 2.18, 0.4)), GLOW)
	text(pick(["อาหาร", "SOUP", "MEAT*", "FRY"]), 0.42, glow(color, 2), p.translated_local(Vector3(0, 0.55, 0.88)))
	for k in 3:
		put(M.cylinder(0.24, 0.18, 0.3, 14), steel, p.translated_local(Vector3(-0.8 + k * 0.75, 1.22, 0.4)))
		put(M.cylinder(0.19, 0.19, 0.06, 12), tarp, p.translated_local(Vector3(-0.8 + k * 0.8, 0.62, 1.5)))
		bar(p * Vector3(-0.8 + k * 0.8, 0, 1.5), p * Vector3(-0.8 + k * 0.8, 0.6, 1.5), 0.03, dark)
	for k in 4:
		put(M.sphere(0.16), glow(Color("ff5a28"), 1.5), p.translated_local(Vector3(-1.2 + k * 0.8, 1.95, 1.2)), GLOW)
	overhead.append(AABB(Vector3(x - 1.7, 2.0, z - 1.5), Vector3(3.4, 0.9, 3.0)))
	steam(p * Vector3(0.0, 1.3, 0.3), 2.2)
	block(x, z, 2.8, 2.6, 2.4)

## Shipping container turned into a home, stacked `n` high.
func pods(x: float, z: float, yaw: float, n: int) -> void:
	for k in n:
		var p := at(x, 0.2 + k * 2.65, z, yaw + (0.0 if k % 2 == 0 else 0.05))
		var m: Dictionary = [rusty, green, tarp, steel][(k + int(absf(x))) % 4]
		box(Vector3(6.0, 2.5, 2.4), m, p.translated_local(Vector3(0, 1.3, 0)), STRUCTURE)
		for s in [-1.0, 1.0]:
			for r in 15:
				box(Vector3(0.18, 2.2, 0.06), m, p.translated_local(Vector3(-2.8 + r * 0.4, 1.3, s * 1.22)))
			box(Vector3(1.3, 0.8, 0.1), dark, p.translated_local(Vector3(1.4, 1.5, s * 1.24)))
			if chance(0.65):
				box(Vector3(1.15, 0.65, 0.12), glow(pick([Color("ff9a4a"), Color("7ad0b0"), Color("ff4a7a")]), 0.9), p.translated_local(Vector3(1.4, 1.5, s * 1.24)), GLOW)
			if chance(0.5):
				ac_unit(p * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(-1.2, 1.6, s * 1.22)))
	bar(at(x, 0, z, yaw) * Vector3(2.7, 0.2, 1.4), at(x, 0, z, yaw) * Vector3(2.7, n * 2.65, 1.4), 0.05, rusty)
