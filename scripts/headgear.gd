extends RefCounted
## Makes room for hair under goggles and headphones. These are modelled for a bare head, so that a thick hairstyle would
## swallow their straps. Here every point of them moves out along the line from the middle of the head, just far enough.
## Hair that hangs over the shoulders is laid over the clothes in the same way, seen from the middle of the chest.

const MIDDLE := Vector3(0, 1.70, 0.02) # of the head, in the space of her model
const CHEST := Vector3(0, 1.36, 0.0)
const HEAD := 1.644 # where the bone of her head begins; his is lower
const COLS := 32 # around the head
const ROWS := 16 # from below to above
const LONG := 1.54 # hair that reaches below this lies on the shoulders
const GAP := 0.003
## What sticks out further than this, a bun or a ponytail, goes over the strap instead of under it.
const MOST := 0.044

static var _fitted := {}
static var _lift := Vector3.ZERO # how much higher than hers this head sits

static func is_gear(surface: String) -> bool:
	return surface.begins_with("Goggle") or surface.begins_with("Headphone")

static func _measure(skeleton: Skeleton3D) -> void:
	_lift.y = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin.y - HEAD

## gear: [file, mesh, surface, material] for every surface that is to move. They are drawn from copies of their own.
static func fit(gear: Array, skeleton: Skeleton3D, head: String) -> void:
	var key := "gear %s %s" % [gear[0][0], head]
	if not _fitted.has(key):
		_measure(skeleton)
		_fitted[key] = _build(gear, skeleton, head)
	for i in gear.size():
		replace(gear[i][1], gear[i][2], gear[i][3], _fitted[key][i], skeleton)

## Lays long hair over a top, and presses a thick collar down under it. hair: [mesh, surface, material] of the head,
## tops: the same for every surface of the top.
static func drape(hair: Array, tops: Array, skeleton: Skeleton3D, key: String) -> void:
	if not _fitted.has(key):
		_measure(skeleton)
		var laid := _laid(hair[0].mesh.surface_get_arrays(hair[1]), tops)
		_fitted[key] = [laid, _pressed(laid.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], tops) if laid else {}]
	if _fitted[key][0]:
		replace(hair[0], hair[1], hair[2], _fitted[key][0], skeleton)
	for i in _fitted[key][1]:
		replace(tops[i][0], tops[i][1], tops[i][2], _fitted[key][1][i], skeleton)

## Puts a changed copy in the place of a surface, and returns it; null when nothing of it is left.
static func replace(mesh: MeshInstance3D, surface: int, m: Material, new: Mesh, skeleton: Skeleton3D) -> MeshInstance3D:
	if new.get_surface_count() == 0: # nothing of it shows
		mesh.set_surface_override_material(surface, load("res://scripts/character.gd")._nothing())
		return null
	new.surface_set_material(0, mesh.mesh.surface_get_material(surface)) # goes by the same name
	var copy := MeshInstance3D.new()
	copy.mesh = new
	copy.skin = mesh.skin
	copy.set_surface_override_material(0, m)
	copy.gi_mode = mesh.gi_mode
	skeleton.add_child(copy)
	copy.skeleton = NodePath("..")
	mesh.set_surface_override_material(surface, load("res://scripts/character.gd")._nothing())
	return copy

## The hair as it lies on a top, or null when it does not reach that far.
static func _laid(a: Array, tops: Array) -> Mesh:
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var low := []
	for i in points.size():
		if points[i].y - _lift.y < LONG + 0.08:
			low.append(i)
	if not low.any(func(i): return points[i].y - _lift.y < LONG):
		return null
	var cloth := _empty(0.0, 2)
	for top in tops:
		if is_gear(top[0].mesh.surface_get_material(top[1]).resource_name):
			continue
		for p: Vector3 in top[0].mesh.surface_get_arrays(top[1])[Mesh.ARRAY_VERTEX]:
			if absf(p.x) < 0.2 and p.y - _lift.y > 1.0:
				var c := _cell(p, CHEST, 2)
				cloth[c] = maxf(cloth[c], p.distance_to(CHEST + _lift))
	for turn in 3: # directions between two points of the cloth
		var full := cloth.duplicate()
		for c in cloth.size():
			if cloth[c] == 0.0:
				for n in _around(c, 2):
					full[c] = maxf(full[c], cloth[n])
		cloth = full
	var near := cloth.duplicate() # a little of what lies beside it, for the edges of collars
	for c in cloth.size():
		var most := 0.0
		for n in _around(c, 2):
			most = maxf(most, cloth[n])
		near[c] = lerpf(cloth[c], most, 0.5)
	cloth = near
	var under := _empty(INF) # the innermost hair
	for i in low:
		var c := _cell(points[i], CHEST)
		under[c] = minf(under[c], points[i].distance_to(CHEST + _lift))
	var deep := under.duplicate()
	for c in under.size():
		for n in _around(c):
			deep[c] = minf(deep[c], under[n])
		if deep[c] == INF:
			deep[c] = 1.0
	for i in low:
		var out := points[i] - CHEST - _lift
		var far := out.length()
		var least := _sample(cloth, points[i], CHEST, 2) + GAP * 3.0
		var layer := maxf(far - _sample(deep, points[i], CHEST), 0.0) * 0.4
		# down the sides it may sink into the shoulders a little, or it would stand out like a cape
		var room := lerpf(0.18, 0.03, smoothstep(0.35, 0.75, absf(out.x) / far))
		var goal := clampf(least + layer, far, far + room)
		points[i] = CHEST + _lift + out / far * lerpf(goal, far, smoothstep(LONG, LONG + 0.08, points[i].y - _lift.y))
	a[Mesh.ARRAY_VERTEX] = points
	var laid := ArrayMesh.new()
	laid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return laid

## The surfaces of a top that would still come through the hair on it, pressed down.
static func _pressed(hair: PackedVector3Array, tops: Array) -> Dictionary:
	var under := _empty(INF, 2)
	for p in hair:
		if p.y - _lift.y < LONG + 0.08:
			var c := _cell(p, CHEST, 2)
			under[c] = minf(under[c], p.distance_to(CHEST + _lift))
	for turn in 2: # strands have few points, so hair on both sides of a place means hair on it
		var full := under.duplicate()
		for c in under.size():
			if under[c] == INF:
				var n := _around(c, 2)
				for pair in [[3, 5], [1, 7], [0, 8], [2, 6]]:
					if n.size() == 9 and under[n[pair[0]]] < INF and under[n[pair[1]]] < INF:
						full[c] = minf(full[c], maxf(under[n[pair[0]]], under[n[pair[1]]]))
		under = full
	var limit := _empty(INF, 2)
	for c in under.size(): # only where there is hair all round
		var covered := 0
		for n in _around(c, 2):
			limit[c] = minf(limit[c], under[n])
			covered += int(under[n] < INF)
		if covered < 8:
			limit[c] = INF
	var out := {}
	for i in tops.size():
		var mesh: Mesh = tops[i][0].mesh
		if is_gear(mesh.surface_get_material(tops[i][1]).resource_name):
			continue
		var a: Array = mesh.surface_get_arrays(tops[i][1])
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var moved := false
		for k in points.size():
			if points[k].y - _lift.y < 1.0:
				continue
			var from := points[k] - CHEST - _lift
			var over := from.length() + GAP * 5.0 - limit[_cell(points[k], CHEST, 2)]
			if over > 0.0:
				points[k] -= from.normalized() * minf(over, 0.09)
				moved = true
		if moved:
			a[Mesh.ARRAY_VERTEX] = points
			out[i] = ArrayMesh.new()
			out[i].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mesh.surface_get_format(tops[i][1]) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	return out

static func _build(gear: Array, skeleton: Skeleton3D, head: String) -> Array:
	var hair := _empty(0.0)
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			# spikes stand on either side of a strap, so only the scalp counts there
			if mesh.mesh.surface_get_material(i).resource_name in ["Hair", "Buzz cut", "Braids"]:
				for p: Vector3 in mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					var c := _cell(p)
					hair[c] = maxf(hair[c], p.distance_to(MIDDLE + _lift))
	var parts := gear.map(func(g): return g[1].mesh.surface_get_arrays(g[2]))
	var inside := _empty(INF)
	for a in parts:
		for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
			var c := _cell(p)
			inside[c] = minf(inside[c], p.distance_to(MIDDLE + _lift))
	var push := _empty(-1.0)
	for c in push.size():
		if inside[c] < INF:
			push[c] = 0.0
			for n in _around(c):
				var need: float = hair[n] + GAP - inside[c]
				if need < MOST:
					push[c] = maxf(push[c], need)
	for turn in 2: # evened out, so that a strap stays smooth
		var even := push.duplicate()
		for c in push.size():
			var sum := 0.0
			var count := 0
			for n in _around(c):
				if push[n] >= 0.0:
					sum += push[n]
					count += 1
			if count:
				even[c] = maxf(sum / count, push[c]) if turn == 0 else sum / count
		push = even
	var out := []
	for i in parts.size():
		var a: Array = parts[i]
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in points.size():
			points[k] += (points[k] - MIDDLE - _lift).normalized() * _sample(push, points[k])
		a[Mesh.ARRAY_VERTEX] = points
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.append(mesh)
	return out

## A value for every direction. fine: how many times closer the directions lie than usual.
static func _empty(value: float, fine := 1) -> PackedFloat32Array:
	var grid := PackedFloat32Array()
	grid.resize(COLS * ROWS * fine * fine)
	grid.fill(value)
	return grid

## Column and row, with fractions, of the direction in which a point lies.
static func _where(p: Vector3, middle: Vector3, fine: int) -> Vector2:
	var d := (p - middle - _lift).normalized()
	return Vector2((atan2(d.x, d.z) / TAU + 0.5) * COLS * fine, (asin(clampf(d.y, -1.0, 1.0)) / PI + 0.5) * ROWS * fine)

static func _cell(p: Vector3, middle := MIDDLE, fine := 1) -> int:
	var w := _where(p, middle, fine)
	return mini(int(w.y), ROWS * fine - 1) * COLS * fine + int(w.x) % (COLS * fine)

static func _around(c: int, fine := 1) -> Array:
	var cols := COLS * fine
	var out := []
	for y in range(maxi(c / cols - 1, 0), mini(c / cols + 2, ROWS * fine)):
		for x in [-1, 0, 1]:
			out.append(y * cols + posmod(c % cols + x, cols))
	return out

static func _sample(grid: PackedFloat32Array, p: Vector3, middle := MIDDLE, fine := 1) -> float:
	var w := _where(p, middle, fine) - Vector2(0.5, 0.5)
	var f := w - w.floor()
	var sum := 0.0
	for y in 2:
		for x in 2:
			var c := clampi(int(floorf(w.y)) + y, 0, ROWS * fine - 1) * COLS * fine + posmod(int(floorf(w.x)) + x, COLS * fine)
			sum += maxf(grid[c], 0.0) * (f.x if x else 1.0 - f.x) * (f.y if y else 1.0 - f.y)
	return sum
