extends Node3D
## What lies outside the glass of the Skyline Loft: a city of its own, seen from a hundred metres up. It is built with the room, stands
## around it in the same places every time, and costs a handful of draw calls: the towers are one multimesh, the cars another.
## All of it fades into the same air (shaders/skyline.gdshaderinc), which takes its colours from the sky of the hour.

const M := preload("res://scripts/mesh_lib.gd")
const DOWN := -104.0 # the street, from the floor of the loft
const BLOCK := 58.0
const ROAD := 17.0
const SHORE := 330.0 # east of here is the harbour
const REACH := 780.0
const TALL := Vector2(-70, -430) # the middle of downtown
const SIGNS := [
	# text, size, colour, where, turned by
	["LUMINA NOVA", 15.0, "ff4d9a", Vector3(-72, 47, -318), 0.05], ["HELIX", 17.0, "7ad8ff", Vector3(62, 33, -330), -0.12],
	["LUCID", 9.0, "b890ff", Vector3(-176, 8, -196), 0.6], ["ORBITAL", 10.0, "ffb050", Vector3(168, 4, -236), -0.5],
	["คลาวด์", 9.0, "50ffc0", Vector3(238, -8, -96), -1.15], ["SYNTHEX", 9.0, "ff6a40", Vector3(-226, -4, -64), 1.25]]
## What the telescope finds, and a word about it.
const SIGHTS := [
	[Vector3(-72, 42, -318), "Lumina Nova says its own name all night, in case it forgets."], [Vector3(30, -8, -205), "The koi of Old Harbour. It has been dead for forty years and has never looked better."],
	[Vector3(62, 30, -330), "Helix. Somebody on the fiftieth floor is still at work."], [Vector3(33, -100, -205), "Forty lanes of people going somewhere else."]]

var _skins: Array[ShaderMaterial] = []
var _koi: MeshInstance3D
var _ahead := 0.0 # of where it would be in its round
var _train: Node3D
var _beams: Array[Node3D] = []
var _t := 0.0
var _rng := RandomNumberGenerator.new()

func build(font: Font) -> void:
	_rng.seed = 2077
	var ground := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(2.0 * REACH, 2.0 * REACH)
	ground.mesh = flat
	ground.position.y = DOWN
	ground.material_override = _skin("skyline_ground", {"block": BLOCK, "road": ROAD, "shore": SHORE})
	_place(ground)
	var edge := MeshInstance3D.new()
	edge.mesh = M.cylinder(REACH - 6.0, REACH - 6.0, 140.0, 48)
	edge.position.y = DOWN + 68.0
	edge.material_override = _skin("skyline_edge")
	_place(edge)
	_towers(font)
	_flyers()
	_track()
	_ghost()
	for e in [[Vector3(-150, -10, -330), "8ab8ff"], [Vector3(120, 0, -400), "ffd0a0"], [Vector3(-260, -20, -180), "ff9ac8"]]:
		var pivot := Node3D.new()
		pivot.position = e[0]
		add_child(pivot)
		_beams.append(pivot)
		var ray := MeshInstance3D.new()
		ray.mesh = M.cylinder(9.0, 0.8, 240.0, 20)
		ray.position.y = 120.0
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/searchlight.gdshader")
		m.set_shader_parameter("colour", Color(e[1]))
		ray.material_override = m
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(ray)

## The sky of the hour colours the air.
func update(dt: float, sky: ShaderMaterial) -> void:
	_t += dt
	for m in _skins:
		for k in ["horizon", "city_glow", "flash"]:
			m.set_shader_parameter(k, sky.get_shader_parameter(k))
	for i in _beams.size():
		_beams[i].rotation = Vector3(0.45 * sin(_t * 0.11 + i * 2.0), 0, 0.5 * sin(_t * 0.09 + i * 1.3))
	var round_ := _t * 0.07 + _ahead
	_koi.position = Vector3(30 + cos(round_) * 58.0, -8 + 5.0 * sin(_t * 0.2), -205 + sin(round_) * 34.0)
	_koi.rotation.y = atan2(-sin(round_) * 58.0, cos(round_) * 34.0)
	_train.position.x = fposmod(_t * 26.0, 1300.0) - 650.0

func _skin(shader: String, with := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for k in with:
		m.set_shader_parameter(k, with[k])
	_skins.append(m)
	return m

func _place(what: GeometryInstance3D, where: Node3D = self) -> void:
	what.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	what.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	where.add_child(what)

func _many(mesh: Mesh, skin: Material, list: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_custom_data(i, list[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = skin
	mi.custom_aabb = AABB(Vector3(-REACH, DOWN, -REACH), Vector3(2 * REACH, 400, 2 * REACH))
	_place(mi)

# ---------- towers ----------
func _towers(font: Font) -> void:
	var boxes := []
	var beacons := []
	var n := int(REACH / BLOCK)
	for i in range(-n, n + 1):
		for k in range(-n, 5):
			var at := Vector2(i, k) * BLOCK
			var far := at.length()
			if far < BLOCK * 0.9 or far > REACH - BLOCK or at.x > SHORE - BLOCK * 0.6:
				continue
			var plot := BLOCK - ROAD - 3.0
			if _rng.randf() < 0.42 and far < 420.0: # four smaller ones, or one that takes the whole block
				for sx in [-1.0, 1.0]:
					for sz in [-1.0, 1.0]:
						_tower(boxes, beacons, at + Vector2(sx, sz) * plot * 0.26, plot * 0.46, far, 0.8)
			else:
				_tower(boxes, beacons, at, plot * _rng.randf_range(0.66, 0.96), far, 1.0)
	# the ones that carry the names
	for s in SIGNS:
		var foot := Vector2(s[3].x, s[3].z)
		var wide: float = s[1] * s[0].length() * 0.62 + 4.0
		var turn := Basis(Vector3.UP, s[4])
		var back: Vector3 = turn * Vector3(0, 0, -wide * 0.36)
		var high: float = s[3].y - DOWN - s[1] * 0.75
		boxes.append([Transform3D(turn * Basis.from_scale(Vector3(wide, high, wide * 0.7)), Vector3(foot.x + back.x, DOWN, foot.y + back.z)), Color(_rng.randf(), 0.25, 0.5, 0.0)])
		boxes.append([Transform3D(turn * Basis.from_scale(Vector3(wide * 0.7, s[1] * 2.6, wide * 0.4)), Vector3(foot.x, DOWN + high, foot.y) + back * 1.2), Color(_rng.randf(), 0.25, 0.6, Color(s[2]).h)])
		var t := TextMesh.new()
		t.text = s[0]
		t.font = font
		t.font_size = 32
		t.pixel_size = s[1] / 32.0
		t.depth = 0.8
		t.curve_step = 4.0
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = _skin("skyline_light", {"colour": Color(s[2]), "power": 2.6})
		mi.transform = Transform3D(turn, s[3])
		_place(mi)
	var cube := BoxMesh.new() # stands on its foot
	var st := SurfaceTool.new()
	st.append_from(cube, 0, Transform3D(Basis(), Vector3(0, 0.5, 0)))
	_many(st.commit(), _skin("skyline_tower"), boxes)
	_many(M.sphere(0.8), _skin("skyline_light", {"colour": Color("ff2a20"), "power": 5.0, "blinks": 1.0}), beacons)

func _tower(boxes: Array, beacons: Array, at: Vector2, wide: float, far: float, tall: float) -> void:
	# low around the loft so that it looks over them, high downtown, and something between elsewhere
	var top := _rng.randf_range(-74.0, -26.0)
	if far > (165.0 if absf(at.x) < 90.0 else 110.0):
		top = _rng.randf_range(-72.0, 6.0) if _rng.randf() < 0.8 else _rng.randf_range(6.0, 44.0)
	var core := 1.0 - smoothstep(70.0, 230.0, at.distance_to(TALL))
	top += core * _rng.randf_range(35.0, 150.0)
	for s in SIGNS + [["", 34.0, "", Vector3(30, -8, -205), 0.0]]: # nothing stands before a name, or in the water of the koi
		top = minf(top, _below(at, wide, s))
	top = DOWN + maxf(16.0, (top - DOWN) * tall)
	var kind := _rng.randi() % 3
	if core > 0.3 and _rng.randf() < 0.6:
		kind = 1
	var size := Vector3(wide * _rng.randf_range(0.75, 1.0), top - DOWN, wide * _rng.randf_range(0.75, 1.0))
	var lit := _rng.randf_range(0.16, 0.5) + 0.12 * core
	var hue := _rng.randf_range(0.01, 1.0) if _rng.randf() < 0.17 + 0.3 * core else 0.0
	var who := Color(_rng.randf(), kind * 0.25, lit, hue)
	var foot := Vector3(at.x, DOWN, at.y)
	boxes.append([Transform3D(Basis.from_scale(size), foot), who])
	var crown := top
	var room := INF
	for s in SIGNS + [["", 34.0, "", Vector3(30, -8, -205), 0.0]]:
		room = minf(room, _below(at, wide, s))
	if size.y > 45.0 and room == INF: # they step back towards the top
		for step in _rng.randi_range(0, 3 if core > 0.2 else 2):
			size = Vector3(size.x * 0.72, _rng.randf_range(5.0, 12.0 + 22.0 * core), size.z * 0.72)
			boxes.append([Transform3D(Basis.from_scale(size), Vector3(at.x, crown, at.y)), who])
			crown += size.y
	if far < 330.0: # what stands on a roof
		for k in _rng.randi_range(1, 4):
			var box := Vector3(_rng.randf_range(2, 6), _rng.randf_range(1.5, 4.5), _rng.randf_range(2, 6))
			var off := Vector2(_rng.randf_range(-0.3, 0.3) * size.x, _rng.randf_range(-0.3, 0.3) * size.z)
			boxes.append([Transform3D(Basis.from_scale(box), Vector3(at.x + off.x, crown, at.y + off.y)), Color(_rng.randf(), 0.0, 0.0, 0.0)])
	if crown > -20.0 and room == INF:
		var mast := _rng.randf_range(6.0, 16.0 + 26.0 * core)
		boxes.append([Transform3D(Basis.from_scale(Vector3(0.7, mast, 0.7)), Vector3(at.x, crown, at.y)), Color(0.5, 0.0, 0.0, 0.0)])
		beacons.append([Transform3D(Basis(), Vector3(at.x, crown + mast, at.y)), Color(0, 0, _rng.randf(), 0)])

## How high something may be that stands between the loft and a sign.
func _below(at: Vector2, wide: float, sign_: Array) -> float:
	var goal := Vector2(sign_[3].x, sign_[3].z)
	var u := at.dot(goal.normalized())
	var reach: float = maxf(20.0, sign_[1] * sign_[0].length() * 0.36) * (u / goal.length()) + wide * 0.7
	if sign_[0] == "":
		reach = 95.0 * minf(u / goal.length(), 1.0) + wide * 0.5
	if u < 0.0 or u > goal.length() + 30.0 + (40.0 if sign_[0] == "" else 0.0) or absf(at.dot(goal.normalized().orthogonal())) > reach:
		return INF
	return lerpf(-6.0, sign_[3].y - sign_[1] * 0.9, minf(u / goal.length(), 1.0)) - 4.0

# ---------- what moves ----------
## Lanes of flying cars between the towers, over the middle of the roads.
func _flyers() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in [[Vector3(4.6, 0.8, 1.9), Vector3.ZERO, Color(0.05, 0.05, 0.07, 0.0)], [Vector3(2.0, 0.6, 1.5), Vector3(-0.2, 0.6, 0), Color(0.03, 0.04, 0.06, 0.0)],
			[Vector3(0.9, 0.45, 2.1), Vector3(2.3, 0, 0), Color(1.0, 0.9, 0.7, 1.0)], [Vector3(0.7, 0.4, 2.1), Vector3(-2.3, 0.05, 0), Color(1.0, 0.05, 0.04, 1.0)], [Vector3(3.4, 0.2, 2.0), Vector3(0, -0.45, 0), Color(0.05, 0.3, 0.45, 1.0)]]:
		var b := BoxMesh.new()
		b.size = part[0]
		var a := b.get_mesh_arrays()
		for i in a[Mesh.ARRAY_INDEX]:
			st.set_color(part[2])
			st.add_vertex(a[Mesh.ARRAY_VERTEX][i] + part[1])
	var list := []
	for e in [ # height, off to the side, turned, how many, metres a second
			[-18.0, -1.5, 0.0, 26, 24.0], [-13.0, -1.5, PI, 24, 22.0], [-34.0, -2.5, 0.0, 26, 20.0], [-30.0, -3.5, PI, 22, 27.0], [9.0, -4.5, 0.0, 20, 30.0],
			[-26.0, 0.5, PI / 2, 26, 22.0], [-21.0, 0.5, -PI / 2, 24, 25.0], [-9.0, -1.5, PI / 2, 22, 28.0], [2.0, 2.5, -PI / 2, 20, 26.0], [-40.0, 1.5, PI / 2, 22, 21.0]]:
		var turn := Basis(Vector3.UP, e[2])
		for k in e[3]:
			var where := Vector3(0, e[0] + _rng.randf_range(-1.0, 1.0), e[1] * BLOCK) if absf(turn.x.x) > 0.5 else Vector3(e[1] * BLOCK, e[0] + _rng.randf_range(-1.0, 1.0), -350.0)
			list.append([Transform3D(turn, where + turn.z * _rng.randf_range(-1.5, 1.5)), Color(e[4], 900.0, (k + _rng.randf_range(0.0, 0.8)) / e[3], 0)])
	_many(st.commit(), _skin("skyline_light", {"flies": 1.0, "power": 2.6}), list)

## An elevated line across the city, and its train.
func _track() -> void:
	var z := -2.5 * BLOCK
	var dark := []
	dark.append([Transform3D(Basis.from_scale(Vector3(1300, 1.6, 4.0)), Vector3(-50, -73, z)), Color(0.3, 0, 0, 0)])
	for k in 22:
		dark.append([Transform3D(Basis.from_scale(Vector3(2.4, 31, 2.4)), Vector3(-650 + k * BLOCK, DOWN, z)), Color(0.3, 0, 0, 0)])
	var st := SurfaceTool.new()
	st.append_from(BoxMesh.new(), 0, Transform3D(Basis(), Vector3(0, 0.5, 0)))
	_many(st.commit(), _skin("skyline_tower"), dark)
	_train = Node3D.new()
	add_child(_train)
	var shine := _skin("skyline_light", {"colour": Color("ffe0a8"), "power": 2.2})
	var hull := _skin("skyline_light", {"colour": Color("28303c"), "power": 0.6})
	for k in 6:
		for part in [[Vector3(15, 3.4, 3.4), 0.0, hull], [Vector3(13.6, 1.1, 3.5), 0.4, shine]]:
			var b := BoxMesh.new()
			b.size = part[0]
			var mi := MeshInstance3D.new()
			mi.mesh = b
			mi.material_override = part[2]
			mi.position = Vector3(-k * 16.0, -69.4 + part[1], z)
			_place(mi, _train)

## Where to point the telescope for one of the SIGHTS: the koi does not wait.
func sight(which: Array) -> Vector3:
	return _koi.global_position if which == SIGHTS[1] else to_global(which[0])

## The koi swims past sideways, while nobody is watching how it got there.
func pass_by() -> void:
	_ahead = PI / 2 - 0.2 - _t * 0.07

## A koi of light, as long as a street, that swims between the towers.
func _ghost() -> void:
	_koi = MeshInstance3D.new()
	add_child(_koi)
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/koi.gdshader")
	_koi.material_override = skin
	_koi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_koi.extra_cull_margin = 8.0 # the shader bends it
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sheet(st, 48, 28, 0.0, func(v: float, u: float): # nose to tail, once around
		var r := _girth(v)
		return Vector3(sin(u * TAU) * r * 0.7, cos(u * TAU) * r, 12.0 - 30.0 * v))
	_sheet(st, 14, 20, 1.0, func(v: float, u: float): # the tail, forked
		var w := u * 2.0 - 1.0
		return Vector3(0, w * (0.8 + 6.4 * pow(v, 0.8)), -17.4 - v * (4.5 + 7.5 * pow(absf(w), 1.4))))
	_sheet(st, 8, 20, 1.0, func(v: float, u: float): # the fin along the back
		var along := 0.24 + 0.42 * u
		return Vector3(0, _girth(along) * 0.97 + v * 4.2 * pow(sin(PI * pow(u, 0.55)), 0.7), 12.0 - 30.0 * along - v * 3.0 * u))
	for s in [-1.0, 1.0]:
		_sheet(st, 10, 14, 1.0, func(v: float, u: float): # the pair it steers with
			var a := 0.35 + 1.15 * u
			var far := v * 7.0 * (0.75 + 0.25 * sin(PI * u))
			return Vector3(s * (2.4 + cos(a) * far), -2.0 - 0.35 * far, 4.5 - u * 1.6 - sin(a) * far))
		_sheet(st, 10, 1, 1.0, func(v: float, u: float): # whiskers
			return Vector3(s * (1.0 + 1.6 * v), -1.4 - 2.2 * v + 0.22 * u * (1.0 - v), 10.8 + 1.4 * sin(v * 2.6)))
	st.index()
	st.generate_normals()
	_koi.mesh = st.commit()

func _girth(v: float) -> float:
	return 4.7 * (sqrt(maxf(0.0, 1.0 - pow((v - 0.32) / 0.32, 2))) if v < 0.32 else pow(1.0 - pow((v - 0.32) / 0.74, 2), 0.9))

## A grid of rows and columns, laid over whatever shape comes back for each point; fin tells the shader that it is as thin as paper.
func _sheet(st: SurfaceTool, rows: int, cols: int, fin: float, shape: Callable) -> void:
	st.set_smooth_group(int(fin))
	for i in rows:
		for k in cols:
			for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var v := float(i + c[0]) / rows
				var u := float(k + c[1]) / cols
				st.set_uv(Vector2(u, v))
				st.set_uv2(Vector2(fin, 0))
				st.add_vertex(shape.call(v, u))