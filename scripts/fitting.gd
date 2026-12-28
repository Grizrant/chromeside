extends RefCounted
## Fits a top and a bottom to each other when somebody puts them on, so that neither comes through the other.
## Every garment was made on its own, over a bare body. Here they are compared all round the trunk: a top that hangs over
## the waist moves out over what is under it, one that is tucked in moves in behind the waistband, and what nobody can see
## is left out. Skirts and tails also get shaders/drape.gdshader, which lays them over the legs in motion.

const Headgear := preload("res://scripts/headgear.gd")
## Skirts that sit so high that a shirt goes inside them.
const HIGH := ["pencil", "plaid", "wrap", "tiered"]
const SKIRTS := ["pencil", "plaid", "wrap", "tiered", "mini", "ruffle"]
const SHIRTS := ["blouse", "work", "club", "summer", "tank", "sport", "lace"]
## Close-fitting tops of hers that also go inside trousers.
const FITTED := ["tank", "blouse"]
## Worn under a jacket or coat.
const UNDER := ["Tank", "Singlet", "Shirt", "Silk blouse"]
const JACKETS := ["Open racing jacket", "Suit jacket", "Overcoat", "Open leather coat"]
const COLS := 64 # around the trunk
const STEP := 0.015 # rows, in metres
const FLOOR := 0.12
const ROWS := 80
const GAP := 0.007
const LAP := 0.04 # how far a garment goes on under the edge of another

static var _done := {}

## Whether this top goes inside this bottom.
static func tucked(top: String, low: String) -> bool:
	var t := top.get_slice("_top_", 1)
	var l := low.get_slice("_low_", 1)
	if top.begins_with("player/female") and t == "lace": # its frill hangs over any waistband
		return false
	if l in HIGH:
		return t in SHIRTS
	return top.begins_with("player/female") and t in FITTED and l != "suit"

## parts: [mesh, surface, material, is it of the top] for every surface of both. legs: hip, knee and ankle, left and right.
## The surfaces that were changed are put in the place of the old ones in parts, null where nothing is left.
## Returns the materials that want to know where the legs are.
static func fit(parts: Array, skeleton: Skeleton3D, top: String, low: String) -> Array:
	var key := top + low
	var skirt := low.get_slice("_low_", 1) in SKIRTS
	if not _done.has(key):
		_done[key] = _work_out(parts, skeleton, "male" if top.contains("/male") else "female", tucked(top, low), skirt)
	var known: Dictionary = _done[key]
	var hanging := []
	for i in parts.size():
		var p: Array = parts[i]
		var m: Material = p[2]
		if known.hang.has(i):
			m = _cloth(m, (0.045 if skirt else 0.03) if p[3] else 0.016)
			hanging.append(m)
			p[2] = m
		if known.new.has(i):
			p[0] = Headgear.replace(p[0], p[1], m, known.new[i], skeleton)
			p[1] = 0
	return [hanging, known.legs] if hanging else []

## The same material on cloth that gives way to the legs.
static func _cloth(m: BaseMaterial3D, gap: float) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = _woven if m.normal_enabled else _plain()
	s.set_shader_parameter("albedo", m.albedo_color)
	s.set_shader_parameter("weave", m.albedo_texture)
	s.set_shader_parameter("bumps", m.normal_texture)
	s.set_shader_parameter("bump", m.normal_scale if m.normal_enabled else 0.0)
	s.set_shader_parameter("rough", m.roughness)
	s.set_shader_parameter("metal", m.metallic)
	s.set_shader_parameter("holes", m.alpha_scissor_threshold if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.0)
	s.set_shader_parameter("gap", gap)
	return s

static var _woven: Shader = preload("res://shaders/drape.gdshader")
static var _smooth: Shader

## The same shader without its two lines on bumps, for models that carry nothing to turn them with.
static func _plain() -> Shader:
	if not _smooth:
		_smooth = Shader.new()
		_smooth.code = "\n".join(Array(_woven.code.split("\n")).filter(func(l): return not l.contains("NORMAL_MAP")))
	return _smooth

static func _grid(value: float) -> PackedFloat32Array:
	var g := PackedFloat32Array()
	g.resize(COLS * ROWS)
	g.fill(value)
	return g

static func _work_out(parts: Array, skeleton: Skeleton3D, look: String, inside: bool, skirt: bool) -> Dictionary:
	var hips := skeleton.get_bone_global_rest(skeleton.find_bone("Hips")).origin
	var joint := skeleton.get_bone_global_rest(skeleton.find_bone("LeftUpLeg")).origin.y
	var knee := skeleton.get_bone_global_rest(skeleton.find_bone("LeftLeg")).origin.y
	var axis := Vector2(0, hips.z)
	var out := {} # for each surface that changes: its new mesh
	var arrays := {}
	var names := {} # for each surface: the bones that its numbers stand for
	var cells := {} # for each surface: the cell of each point, or -1
	var under := _grid(0.0) # outside of the bottom
	var over := _grid(INF) # inside of the top
	var outer := _grid(0.0) # outside of the top
	var limbs := []
	var jacket := parts.any(func(p): return p[3] and p[0].mesh.surface_get_material(p[1]).resource_name in JACKETS)
	for i in parts.size():
		var name_: String = parts[i][0].mesh.surface_get_material(parts[i][1]).resource_name
		if name_.begins_with("Skin") or Headgear.is_gear(name_) or name_.contains("loves") or name_.contains("atch"):
			if name_ == "Skin" and not parts[i][3]:
				limbs.append(parts[i][0].mesh.surface_get_arrays(parts[i][1])[Mesh.ARRAY_VERTEX])
			continue
		if name_ == "Tights":
			limbs.append(parts[i][0].mesh.surface_get_arrays(parts[i][1])[Mesh.ARRAY_VERTEX])
			continue
		if not parts[i][3] and not name_ in load("res://scripts/character.gd").CLOTH: # shoes, boots and straps
			continue
		if parts[i][0].mesh.surface_get_array_len(parts[i][1]) == 0:
			continue
		var a: Array = parts[i][0].mesh.surface_get_arrays(parts[i][1])
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if not parts[i][3] and not skirt:
			limbs.append(points)
		names[i] = _names(parts[i][0].skin, skeleton)
		var at := PackedInt32Array()
		at.resize(points.size())
		var any := false
		var shirt: bool = parts[i][3] and jacket and UNDER.any(func(n): return name_.begins_with(n))
		for k in points.size():
			var p := points[k]
			at[k] = -1
			if shirt and p.y < joint + 0.1: # its tail is tucked in
				at[k] = -2
				any = true
				continue
			if p.y < FLOOR or absf(p.x) > 0.34 or p.y > FLOOR + ROWS * STEP - 0.01:
				continue
			var d := Vector2(p.x, p.z) - axis
			var r := d.length()
			var c := int((p.y - FLOOR) / STEP) * COLS + int((d.angle() / TAU + 0.5) * COLS) % COLS
			if parts[i][3]:
				var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
				var each := bones.size() / points.size()
				var bone: String = names[i][bones[k * each]]
				if bone.contains("Arm") or bone.contains("Hand"):
					continue
				over[c] = minf(over[c], r)
				outer[c] = maxf(outer[c], r)
			else:
				under[c] = maxf(under[c], r)
			at[k] = c
			any = true
		if any:
			arrays[i] = a
			cells[i] = at
	for turn in 4: # directions between two points
		_fill(under, 0.0)
		_fill(over, INF)
		_fill(outer, 0.0)
	# the upper edge of the bottom, and the lower edge of the top
	var brim := PackedInt32Array()
	var hem := PackedInt32Array()
	for x in COLS:
		var high := -1
		var deep := ROWS
		for y in ROWS:
			if under[y * COLS + x] > 0.0:
				high = y
			if over[y * COLS + x] < INF and deep == ROWS:
				deep = y
		brim.append(high)
		hem.append(deep)
	if skirt: # hips and thighs high up under a skirt are never seen, so they cannot come through it either
		var low_edge := PackedFloat32Array()
		for x in COLS:
			var y := 0
			while y < ROWS and under[y * COLS + x] == 0.0:
				y += 1
			low_edge.append(maxf(y * STEP + FLOOR + 0.1, joint - 0.12))
		for i in parts.size():
			var mesh: Mesh = parts[i][0].mesh
			if parts[i][3] or not mesh.surface_get_material(parts[i][1]).resource_name in ["Skin", "Tights"]:
				continue
			var a: Array = mesh.surface_get_arrays(parts[i][1])
			var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var gone := PackedByteArray()
			gone.resize(points.size())
			for k in points.size():
				var d := Vector2(points[k].x, points[k].z) - axis
				gone[k] = int(points[k].y > low_edge[int((d.angle() / TAU + 0.5) * COLS) % COLS])
			_drop(a, gone, 1)
			out[i] = _made(a)
	var push := _grid(0.0)
	for x in COLS:
		for y in range(0, brim[x] + 1):
			var c := y * COLS + x
			if over[c] == INF or under[c] == 0.0:
				continue
			push[c] = minf(under[c] - GAP * 1.5 - outer[c], 0.0) if inside else clampf(under[c] + (GAP * 3.0 if skirt and y * STEP + FLOOR < joint else GAP) - over[c], 0.0, 0.16)
	push = _even(push, inside)
	for x in COLS: # eases off above the edge
		for y in range(maxi(brim[x] + 1, 0), mini(brim[x] + 7, ROWS)):
			push[y * COLS + x] = push[maxi(brim[x], 0) * COLS + x] * (1.0 - (y - brim[x]) / 7.0)
	var hang := {}
	var legs := _thick(limbs, skeleton)
	var pillars := [] # the thighs and calves as the clothes were made over them, as in the shader
	for i in 6:
		var o := skeleton.get_bone_global_rest(skeleton.find_bone(LEGS[i])).origin
		pillars.append(Vector4(o.x, o.y, o.z, legs[i % 3]))
	var lap := int(LAP / STEP)
	for i in arrays:
		var a: Array = arrays[i]
		var at: PackedInt32Array = cells[i]
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var is_top: bool = parts[i][3]
		var name_: String = parts[i][0].mesh.surface_get_material(parts[i][1]).resource_name
		var gone := PackedByteArray()
		gone.resize(points.size())
		var slack := PackedColorArray()
		slack.resize(points.size())
		var hangs := false
		var cut := false
		for k in points.size():
			var c := at[k]
			slack[k] = Color(0, 0, 0, 0)
			if c == -2:
				gone[k] = 1
				cut = true
			if c < 0:
				continue
			var p := points[k]
			var x := c % COLS
			var y := c / COLS
			if is_top:
				var d := Vector2(p.x, p.z) - axis
				var move := _sample(push, d, p.y)
				if move != 0.0:
					d += d.normalized() * maxf(move, 0.02 - d.length())
					points[k] = Vector3(d.x + axis.x, p.y, d.y + axis.y)
			if is_top and inside and y < brim[x] - lap:
				gone[k] = 1
				cut = true
			elif not is_top and not inside and y > hem[x] + (lap if y * STEP + FLOOR > joint - 0.1 else 9) and over[c] < INF:
				gone[k] = 1
				cut = true
			if (is_top and not inside) or (not is_top and skirt):
				slack[k].a = smoothstep(joint + 0.05, joint - 0.06, p.y)
				slack[k].r = smoothstep(knee + 0.08, knee - 0.1, p.y)
				var side := (Vector2(p.x, p.z) - axis).normalized()
				slack[k].g = side.x * 0.5 + 0.5
				slack[k].b = side.y * 0.5 + 0.5
				if slack[k].a > 0.0 and gone[k] == 0:
					hangs = true
		if hangs:
			var width: float = (0.045 if skirt else 0.03) if is_top else 0.016
			var rest := PackedVector2Array() # how far the shader would push while standing still: the shape of the cloth is right then
			rest.resize(points.size())
			for k in points.size():
				if slack[k].a > 0.0:
					var side := (Vector2(points[k].x, points[k].z) - axis).normalized()
					var way := Vector3(side.x, 0, side.y)
					for l in [0, 3]:
						rest[k].x = maxf(rest[k].x, _press(points[k], way, pillars[l], pillars[l + 1], width))
						if slack[k].r > 0.0:
							rest[k].x = maxf(rest[k].x, minf(_press(points[k], way, pillars[l + 1], pillars[l + 2], width), 0.05 + 0.2 * slack[k].r))
			a[Mesh.ARRAY_TEX_UV2] = rest
			_follow(a, slack, names[i], joint, knee)
		if is_top or cut or hangs:
			a[Mesh.ARRAY_VERTEX] = points
			if hangs:
				a[Mesh.ARRAY_COLOR] = slack
				hang[i] = true
			if cut:
				_drop(a, gone, 3)
			out[i] = _made(a)
	_sink(parts, out, STRAPS[look])
	return {"new": out, "hang": hang, "legs": legs}

## The same sum as leg() in shaders/drape.gdshader.
static func _press(p: Vector3, way: Vector3, a: Vector4, b: Vector4, width: float) -> float:
	var from := Vector3(a.x, a.y, a.z)
	var d := Vector3(b.x, b.y, b.z) - from
	var w := p - from
	var od := way.dot(d)
	var s := clampf((w.dot(d) - w.dot(way) * od) / maxf(d.dot(d) - od * od, 0.0001), 0.0, 1.0)
	var c := from + d * s
	var t := (c - p).dot(way)
	var r := lerpf(a.w, b.w, s) + width
	var aside := (p + way * t - c).length() / r
	return maxf(0.0, t + 1.06 * r * (1.0 - smoothstep(0.0, 1.0, aside * 0.5))) * (1.0 - smoothstep(1.0, 2.0, aside))

static func _names(skin: Skin, skeleton: Skeleton3D) -> PackedStringArray:
	var list := PackedStringArray()
	for b in skin.get_bind_count():
		var bone := skin.get_bind_bone(b)
		list.append(skin.get_bind_name(b) if bone < 0 else skeleton.get_bone_name(bone))
	return list

## Every hanging garment follows the legs by the same rule, which depends only on the place, so that a coat and the skirt under it
## swing as one. The rule is even from side to side, so cloth between the legs is not torn either.
static func _follow(a: Array, slack: PackedColorArray, names: PackedStringArray, joint: float, knee: float) -> void:
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / points.size()
	var hips := names.find("Hips")
	var legs := [names.find("LeftUpLeg"), names.find("RightUpLeg"), names.find("LeftLeg"), names.find("RightLeg")]
	for k in points.size():
		if slack[k].a == 0.0:
			continue
		var p := points[k]
		var much := smoothstep(joint + 0.05, joint - 0.04, p.y)
		var leg := smoothstep(joint + 0.05, joint - 0.1, p.y)
		var calf := smoothstep(knee + 0.08, knee - 0.12, p.y) * leg
		var left := smoothstep(-0.1, 0.1, p.x)
		var share := {hips: 1.0 - leg, legs[0]: (leg - calf) * left, legs[1]: (leg - calf) * (1.0 - left),
				legs[2]: calf * left, legs[3]: calf * (1.0 - left)}
		for b in share:
			share[b] *= much
		if much < 1.0:
			for j in each:
				var b := bones[k * each + j]
				share[b] = share.get(b, 0.0) + weights[k * each + j] * (1.0 - much)
		var order := share.keys()
		order.sort_custom(func(m, n): return share[m] > share[n])
		var sum := 0.0
		for j in each:
			sum += share[order[j]] if j < order.size() else 0.0
		for j in each:
			bones[k * each + j] = order[j] if j < order.size() else 0
			weights[k * each + j] = share[order[j]] / sum if j < order.size() else 0.0
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights

const DEEP := 0.004 # how far skin stays below the cloth over it
const CELL := 0.024
const STRAPS := {"female": 1.415, "male": 1.385} # above this a tank top is only straps

## Puts the layers of a top in order.
## Skin, and a shirt under a jacket, moves in a little wherever the cloth over it would not cover it.
static func _sink(parts: Array, out: Dictionary, height: float) -> void:
	var layers := [[], [], []] # skin, what is worn under a jacket, and the rest
	for i in parts.size():
		if not parts[i][3] or out.has(i) and out[i].get_surface_count() == 0:
			continue
		var name_: String = parts[i][0].mesh.surface_get_material(parts[i][1]).resource_name
		if name_ == "Skin":
			layers[0].append(i)
		elif UNDER.any(func(n): return name_.begins_with(n)):
			layers[1].append(i)
		elif not (Headgear.is_gear(name_) or name_.contains("loves") or name_.contains("atch")):
			layers[2].append(i)
	if layers[2].is_empty(): # a shirt on its own
		layers[2] = layers[1]
		layers[1] = []
	for i in layers[2]: # pads that are sewn on lie on top of the leather
		if parts[i][0].mesh.surface_get_material(parts[i][1]).resource_name.ends_with("panels"):
			var a: Array = out[i].surface_get_arrays(0) if out.has(i) else parts[i][0].mesh.surface_get_arrays(parts[i][1])
			var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for k in points.size():
				points[k] += a[Mesh.ARRAY_NORMAL][k] * 0.006
			a[Mesh.ARRAY_VERTEX] = points
			out[i] = _made(a)
	for i in layers[1].duplicate(): # the straps of a tank top would come through the shoulders and the collar of a jacket
		var name_: String = parts[i][0].mesh.surface_get_material(parts[i][1]).resource_name
		if not (name_.begins_with("Tank") or name_.begins_with("Singlet")):
			continue
		var a: Array = out[i].surface_get_arrays(0) if out.has(i) else parts[i][0].mesh.surface_get_arrays(parts[i][1])
		var gone := PackedByteArray()
		gone.resize(a[Mesh.ARRAY_VERTEX].size())
		for k in gone.size():
			gone[k] = int(a[Mesh.ARRAY_VERTEX][k].y > height or name_.ends_with("sewn bindings"))
		_drop(a, gone, 1)
		out[i] = _made(a)
		if out[i].get_surface_count() == 0:
			layers[1].erase(i)
	var cloth := {} # the points of the cloth, by where they are
	for step in [2, 1]:
		for i in layers[step]:
			for p: Vector3 in (out[i].surface_get_arrays(0) if out.has(i) else parts[i][0].mesh.surface_get_arrays(parts[i][1]))[Mesh.ARRAY_VERTEX]:
				var c := Vector3i((p / CELL).floor())
				if not cloth.has(c):
					cloth[c] = PackedVector3Array()
				cloth[c].append(p)
		for i in layers[step - 1]:
			var a: Array = out[i].surface_get_arrays(0) if out.has(i) else parts[i][0].mesh.surface_get_arrays(parts[i][1])
			var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var moved := false
			for k in points.size():
				var p := points[k]
				var c := Vector3i((p / CELL).floor())
				var best := CELL * CELL
				var cover := Vector3.INF
				for x in [-1, 0, 1]:
					for y in [-1, 0, 1]:
						for z in [-1, 0, 1]:
							var near = cloth.get(c + Vector3i(x, y, z))
							if near:
								for q: Vector3 in near:
									var far := p.distance_squared_to(q)
									if far < best:
										best = far
										cover = q
				if best < CELL * CELL:
					var lack := DEEP - (cover - p).dot(normals[k])
					if lack > 0.0:
						points[k] = p - normals[k] * minf(lack, 0.014)
						moved = true
			if moved:
				a[Mesh.ARRAY_VERTEX] = points
				out[i] = _made(a)

## Leaves out the triangles with at least this many of their corners gone.
static func _drop(a: Array, gone: PackedByteArray, corners: int) -> void:
	var old: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for t in range(0, old.size(), 3):
		if gone[old[t]] + gone[old[t + 1]] + gone[old[t + 2]] < corners:
			kept.append_array(old.slice(t, t + 3))
	a[Mesh.ARRAY_INDEX] = kept

static func _made(a: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if a[Mesh.ARRAY_INDEX].size():
		var many: bool = a[Mesh.ARRAY_BONES].size() == a[Mesh.ARRAY_VERTEX].size() * 8
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if many else 0)
	return mesh

## Cells without a value get the one beside them.
static func _fill(g: PackedFloat32Array, none: float) -> void:
	var old := g.duplicate()
	for y in ROWS:
		for x in COLS:
			var c := y * COLS + x
			if old[c] != none:
				continue
			var left := old[y * COLS + posmod(x - 1, COLS)]
			var right := old[y * COLS + (x + 1) % COLS]
			var below := old[c - COLS] if y > 0 else none
			var above := old[c + COLS] if y < ROWS - 1 else none
			if left != none and right != none:
				g[c] = (left + right) * 0.5
			elif below != none and above != none:
				g[c] = (below + above) * 0.5
			elif int(left != none) + int(right != none) + int(below != none) + int(above != none) > 1:
				g[c] = left if left != none else right

static func _even(g: PackedFloat32Array, inside: bool) -> PackedFloat32Array:
	for turn in 2:
		var old := g.duplicate()
		for y in ROWS:
			for x in COLS:
				var sum := 0.0
				var most := 0.0
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var v := old[clampi(y + dy, 0, ROWS - 1) * COLS + posmod(x + dx, COLS)]
						sum += v
						most = minf(most, v) if inside else maxf(most, v)
				g[y * COLS + x] = most if turn == 0 else sum / 9.0
	return g

static func _sample(g: PackedFloat32Array, d: Vector2, height: float) -> float:
	var x := (d.angle() / TAU + 0.5) * COLS - 0.5
	var y := clampf((height - FLOOR) / STEP - 0.5, 0.0, ROWS - 1.001)
	var x0 := posmod(int(floorf(x)), COLS)
	var x1 := (x0 + 1) % COLS
	var y0 := int(y)
	return lerpf(lerpf(g[y0 * COLS + x0], g[y0 * COLS + x1], x - floorf(x)), lerpf(g[(y0 + 1) * COLS + x0], g[(y0 + 1) * COLS + x1], x - floorf(x)), y - y0)

const LEGS := ["LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]

## How thick the legs are at the hip, the knee and the ankle, with whatever they have on.
static func _thick(limbs: Array, skeleton: Skeleton3D) -> Array:
	var most := [0.0, 0.0, 0.0]
	var hip := skeleton.get_bone_global_rest(skeleton.find_bone(LEGS[0])).origin
	var knee := skeleton.get_bone_global_rest(skeleton.find_bone(LEGS[1])).origin
	var foot := skeleton.get_bone_global_rest(skeleton.find_bone(LEGS[2])).origin
	for points: PackedVector3Array in limbs:
		for k in range(0, points.size(), 2):
			var p := points[k]
			if p.x < 0.01 or p.y > hip.y - 0.12:
				continue
			for part in 2:
				var a: Vector3 = [hip, knee][part]
				var b: Vector3 = [knee, foot][part]
				var s := (p - a).dot(b - a) / (b - a).length_squared()
				if s < 0.0 or s > 1.0:
					continue
				var r := p.distance_to(a + (b - a) * s)
				if r < 0.16:
					var end := part + (1 if s > 0.6 else 0)
					most[end] = maxf(most[end], r)
	return [maxf(most[0], 0.07), maxf(most[1], 0.055) + 0.008, maxf(most[2], 0.04)]
