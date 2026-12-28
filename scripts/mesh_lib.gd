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
		m.rings = 1
		_cache[key] = m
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
