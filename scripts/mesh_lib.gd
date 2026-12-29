extends RefCounted
## Shared procedural meshes and materials. Everything is bevelled or rounded and cached.

static var _cache := {}

static func pbr(color: Color, rough := 0.5, metal := 0.0, emit := 0.0, clearcoat := 0.0) -> StandardMaterial3D:
	var key := "m%s|%s|%s|%s|%s" % [color, rough, metal, emit, clearcoat]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	if clearcoat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = clearcoat
		m.clearcoat_roughness = 0.08
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cache[key] = m
	return m

static func neon(color: Color, energy := 3.0) -> StandardMaterial3D:
	var key := "n%s|%s" % [color, energy]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color * 0.3
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		_cache[key] = m
	return _cache[key]

## Rounded-rectangle outline in the XZ plane, counter-clockwise seen from above.
static func outline(w: float, d: float, r: float, seg := 8) -> PackedVector2Array:
	var p := PackedVector2Array()
	r = min(r, min(w, d) * 0.5 - 0.001)
	var quads := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for q in 4:
		for i in seg + 1:
			var a := (q + float(i) / seg) * PI * 0.5
			p.append(Vector2(quads[q].x * (w * 0.5 - r) + cos(a) * r, quads[q].y * (d * 0.5 - r) + sin(a) * r))
	return p

## Vertical extrusion of an outline with a chamfered top edge. `base` closes the underside, `sharp` keeps corners hard. UV.x is metres around the wall.
static func prism(pts: PackedVector2Array, h: float, cap := true, bevel := 0.0, base := false, sharp := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var rings: Array = [[1.0, 0.0], [1.0, h - bevel]]
	var inner := pts.duplicate()
	if bevel > 0.0:
		for i in n:
			inner[i] = pts[i] - pts[i].normalized() * bevel
		rings.append([0.0, h])
	for s in rings.size() - 1:
		var u := 0.0
		for i in n:
			var a := pts[i] if rings[s][0] == 1.0 else inner[i]
			var b := pts[(i + 1) % n] if rings[s][0] == 1.0 else inner[(i + 1) % n]
			var c := pts[i] if rings[s + 1][0] == 1.0 else inner[i]
			var d := pts[(i + 1) % n] if rings[s + 1][0] == 1.0 else inner[(i + 1) % n]
			var seg_len := pts[i].distance_to(pts[(i + 1) % n])
			if seg_len < 0.0001:
				continue
			var y0: float = rings[s][1]
			var y1: float = rings[s + 1][1]
			var v := [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(c.x, y1, c.y), Vector3(d.x, y1, d.y)]
			# smooth normals around the rounded corners
			var na := _side_normal(pts, i)
			var nb := _side_normal(pts, (i + 1) % n)
			if sharp:
				var along := (pts[(i + 1) % n] - pts[i]).normalized()
				na = Vector3(along.y, 0, -along.x)
				nb = na
			var lift := 0.0 if s == 0 else 1.0
			var uvs := [Vector2(u, y0), Vector2(u + seg_len, y0), Vector2(u, y1), Vector2(u + seg_len, y1)]
			var nrm := [na, nb, na, nb]
			for k in [0, 1, 2, 2, 1, 3]:
				var nv: Vector3 = nrm[k]
				st.set_normal(Vector3(nv.x, lift, nv.z).normalized())
				st.set_uv(uvs[k])
				st.add_vertex(v[k])
			u += seg_len
	if cap:
		var top := inner if bevel > 0.0 else pts
		for i in n:
			var a := top[i]
			var b := top[(i + 1) % n]
			if a.distance_to(b) < 0.0001:
				continue
			for p in [Vector3(0, h, 0), Vector3(a.x, h, a.y), Vector3(b.x, h, b.y)]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(p.x, p.z))
				st.add_vertex(p)
	if base:
		for i in n:
			var a := pts[i]
			var b := pts[(i + 1) % n]
			if a.distance_to(b) < 0.0001:
				continue
			for p in [Vector3.ZERO, Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y)]:
				st.set_normal(Vector3.DOWN)
				st.set_uv(Vector2(p.x, p.z))
				st.add_vertex(p)
	st.generate_tangents()
	var mesh := st.commit()
	mesh.set_meta("arrays", st.commit_to_arrays()) # for city_kit.gd, which merges it with others
	return mesh

static func _side_normal(pts: PackedVector2Array, i: int) -> Vector3:
	var n := pts.size()
	var prev := pts[(i - 1 + n) % n]
	var k := 2
	while prev.distance_to(pts[i]) < 0.0001 and k < 4:
		prev = pts[(i - k + n) % n]
		k += 1
	var nxt := pts[(i + 1) % n]
	k = 2
	while nxt.distance_to(pts[i]) < 0.0001 and k < 4:
		nxt = pts[(i + k) % n]
		k += 1
	var t := (nxt - prev).normalized()
	return Vector3(t.y, 0, -t.x)

static func rounded_box(w: float, h: float, d: float, r := 0.1, bevel := 0.05) -> ArrayMesh:
	var key := "rb%.2f|%.2f|%.2f|%.2f|%.2f" % [w, h, d, r, bevel]
	if not _cache.has(key):
		_cache[key] = prism(outline(w, d, r, 4), h, true, min(bevel, h * 0.4))
	return _cache[key]

## Something stuffed, standing on y = 0: boxy with round edges the smaller `edge` is. dent: how deep a head has sunk into the top.
static func cushion(w: float, h: float, d: float, edge := 0.5, dent := 0.0) -> ArrayMesh:
	var key := "cu%.2f|%.2f|%.2f|%.2f|%.2f" % [w, h, d, edge, dent]
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var round_ := func(v: float, e: float) -> float: return signf(v) * pow(absf(v), e)
	var n := 48
	var rows := 20
	for j in rows + 1:
		var b := PI * (float(j) / rows - 0.5)
		for i in n + 1:
			var a := TAU * i / n
			var out: float = round_.call(cos(b), edge)
			var p := Vector3(out * round_.call(cos(a), edge) * w * 0.5, (round_.call(sin(b), edge) + 1.0) * h * 0.5, out * round_.call(sin(a), edge) * d * 0.5)
			if p.y > h * 0.5:
				p.y -= dent * exp(-pow(p.x / 0.34, 2.0) - pow(p.z / 0.3, 2.0))
			st.set_uv(Vector2(p.x, p.z + p.y))
			st.add_vertex(p)
	for j in rows:
		for i in n:
			var k := j * (n + 1) + i
			for v in [k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1]:
				st.add_index(v)
	st.generate_normals()
	_cache[key] = st.commit()
	return _cache[key]

static func sphere(r: float) -> SphereMesh:
	var key := "s%.3f" % r
	if not _cache.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 24
		m.rings = 12
		_cache[key] = m
	return _cache[key]

static func capsule(r: float, h: float) -> CapsuleMesh:
	var key := "c%.3f|%.3f" % [r, h]
	if not _cache.has(key):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 20
		m.rings = 6
		_cache[key] = m
	return _cache[key]

static func cylinder(top: float, bottom: float, h: float, seg := 24) -> CylinderMesh:
	var key := "y%.3f|%.3f|%.3f|%d" % [top, bottom, h, seg]
	if not _cache.has(key):
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = h
		m.radial_segments = seg
		m.rings = 0 # nothing bends them, so no triangles in between
		_cache[key] = m
	return _cache[key]

static func _made(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.set_meta("arrays", a)
	return mesh

## Two triangles between four corners given row by row, facing `out`.
static func _quad(ix: PackedInt32Array, v: PackedVector3Array, a: int, b: int, c: int, d: int, out: Vector3) -> void:
	for t in [[a, b, c], [c, b, d]]:
		if (v[t[1]] - v[t[0]]).cross(v[t[2]] - v[t[0]]).dot(out) > 0.0:
			ix.append_array([t[0], t[2], t[1]])
		else:
			ix.append_array(t)

## Something turned on a lathe: `side` holds (radius, height) from the foot to the top. A `span` of PI gives the half towards +z.
static func turned(side: Array, seg := 14, span := TAU) -> ArrayMesh:
	var key := "l%s|%d|%.1f" % [side, seg, span]
	if _cache.has(key):
		return _cache[key]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in side.size():
		var t: Vector2 = (side[mini(k + 1, side.size() - 1)] - side[maxi(k - 1, 0)]).normalized()
		for i in seg + 1:
			var a := span * i / seg
			var out := Vector3(cos(a), 0, sin(a))
			v.append(out * side[k].x + Vector3(0, side[k].y, 0))
			n.append((out * t.y + Vector3(0, -t.x, 0)).normalized())
			uv.append(Vector2(float(i) / seg, side[k].y))
			if k and i:
				var e := v.size() - 1
				_quad(ix, v, e - seg - 2, e - seg - 1, e - 1, e, n[e] + n[e - seg - 1])
	_cache[key] = _made(v, n, uv, ix)
	return _cache[key]

## One flat leaf, pointed at both ends.
static func leaf(w: float, h: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	for p in [Vector2(0, -0.5), Vector2(-0.42, -0.14), Vector2(0.42, -0.14), Vector2(-0.36, 0.18), Vector2(0.36, 0.18), Vector2(0, 0.5)]:
		v.append(Vector3(p.x * w, p.y * h, 0))
		n.append(Vector3.BACK)
		uv.append(p + Vector2(0.5, 0.5))
	return _made(v, n, uv, PackedInt32Array([0, 1, 2, 2, 1, 3, 2, 3, 4, 4, 3, 5]))

## A strip with the cross-section `cut`, given as (inwards, up), swept along a line. `out` points away from the inside at every point of it.
## UV.x is metres along the line.
static func swept(line: PackedVector2Array, out: PackedVector2Array, cut: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var u := 0.0
	var m := cut.size()
	for i in line.size():
		if i:
			u += line[i].distance_to(line[i - 1])
		for k in m:
			var t: Vector2 = (cut[mini(k + 1, m - 1)] - cut[maxi(k - 1, 0)]).normalized()
			var p: Vector2 = line[i] - out[i] * cut[k].x
			v.append(Vector3(p.x, cut[k].y, p.y))
			n.append(Vector3(out[i].x * t.y, t.x, out[i].y * t.y).normalized())
			uv.append(Vector2(u, k))
			if i and k:
				var e := v.size() - 1
				_quad(ix, v, e - m - 1, e - m, e - 1, e, n[e] + n[e - m - 1])
	return _made(v, n, uv, ix)

const NOSE := [Vector2(0, 0), Vector2(0, 0.1), Vector2(0.012, 0.145), Vector2(0.045, 0.182), Vector2(0.095, 0.2), Vector2(0.16, 0.206), Vector2(0.34, 0.206)]

## The kerb round a block of 31.4 m, with a rounded nose. `closed`: sides that have no street, as in ground.gdshader.
static func kerb(closed: Vector4) -> ArrayMesh:
	var key := "kerb%s" % closed
	if _cache.has(key):
		return _cache[key]
	var line := PackedVector2Array()
	var out := PackedVector2Array()
	var pieces: Array = []
	for q in 5: # the first corner comes twice, to close the ring
		for i in 13:
			var a := (q + i / 12.0) * PI * 0.5
			var o := Vector2(cos(a), sin(a))
			var c: Vector2 = Vector2(1 if q % 4 in [0, 3] else -1, 1 if q % 4 < 2 else -1) * 11.5
			var p: Vector2 = c + o * 4.2
			var gone: bool = p.x > 11.6 and closed.x > 0.5 or p.y > 11.6 and closed.y > 0.5 or p.x < -11.6 and closed.z > 0.5 or p.y < -11.6 and closed.w > 0.5
			if gone:
				if line.size() > 1:
					pieces.append(swept(line, out, NOSE))
				line.clear()
				out.clear()
			else:
				line.append(p)
				out.append(o)
			if q == 4:
				break
	if line.size() > 1:
		pieces.append(swept(line, out, NOSE))
	var st := SurfaceTool.new()
	for m in pieces:
		st.append_from(m, 0, Transform3D())
	_cache[key] = st.commit()
	return _cache[key]

## A straight piece of the same kerb, facing +z.
static func kerb_strip(long: float) -> ArrayMesh:
	return swept(PackedVector2Array([Vector2(-long * 0.5, 0), Vector2(long * 0.5, 0)]), PackedVector2Array([Vector2.DOWN, Vector2.DOWN]), NOSE)

## A strip of awning, `w` wide and one metre deep: bulging cloth and a scalloped edge that hangs down at the front (+z).
static func scallop(w: float) -> ArrayMesh:
	var key := "scallop%.2f" % w
	if _cache.has(key):
		return _cache[key]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var cols := 6
	for face in [1.0, -1.0]: # the top, and the same seen from below
		var first := v.size()
		for k in 9:
			for i in cols + 1:
				var x := float(i) / cols
				var p := Vector3((x - 0.5) * w, 0, 0)
				var out := Vector3.BACK
				if k < 7:
					var t := k / 6.0
					p.z = sin(t * PI * 0.5) * 0.94 + t * 0.06
					p.y = -0.4 * (1.0 - cos(t * PI * 0.42))
					out = Vector3(0, 1.0, 0.25 + t * 1.1)
				else:
					p.z = 1.005
					p.y = -0.4 * (1.0 - cos(PI * 0.42)) - 0.1 * (k - 6) - (0.1 * sqrt(maxf(0.0, 1.0 - pow(2.0 * x - 1.0, 2))) if k == 8 else 0.0)
				v.append(p - out.normalized() * (0.0 if face > 0 else 0.015))
				n.append(out.normalized() * face)
				uv.append(Vector2(x, k))
				if k and i:
					var e := v.size() - 1
					_quad(ix, v, e - cols - 2, e - cols - 1, e - 1, e, n[e] + n[e - cols - 1])
	_cache[key] = _made(v, n, uv, ix)
	return _cache[key]

## A plate with round corners that stands upright and faces +z.
static func plate(w: float, h: float, d: float, r := 0.15, bevel := 0.03) -> ArrayMesh:
	var key := "plate%.2f|%.2f|%.2f|%.2f" % [w, h, d, r]
	if not _cache.has(key):
		var flat := prism(outline(w, h, r, 5), d, true, minf(bevel, d * 0.4))
		var a: Array = flat.get_meta("arrays").duplicate()
		var turn := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 0))
		a[Mesh.ARRAY_VERTEX] = turn * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		a[Mesh.ARRAY_NORMAL] = turn * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		a[Mesh.ARRAY_TANGENT] = null
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.set_meta("arrays", a)
		_cache[key] = mesh
	return _cache[key]

static func torus(inner: float, outer: float) -> TorusMesh:
	var key := "t%.3f|%.3f" % [inner, outer]
	if not _cache.has(key):
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 48
		m.ring_segments = 12
		_cache[key] = m
	return _cache[key]

static func add(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
