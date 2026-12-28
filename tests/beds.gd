extends "res://tests/tour.gd"
## Every bed the player sleeps in, with both bodies, on the back and on the side: head, hands and feet stay on the mattress, the
## head lies on the pillow, and nothing sinks in or hovers.
## godot --headless --fixed-fps 20 --path . res://tests/beds.tscn
## Pictures: godot --fixed-fps 20 --path . res://tests/beds.tscn -- shots bed=home,loft look=female bare out=/tmp/x
const BEDS := {"home": "home", "loft": "loft", "pod": "capsules", "sea": "hotel", "dream": "dream"}
var bad := 0
var bare := false

func _run() -> void:
	var beds: Array = BEDS.keys()
	var looks: Array = main.State.LOOKS.keys()
	var fits := ["techwear", "coat"]
	var shots := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("bed="):
			beds = Array(a.substr(4).split(","))
		elif a.begins_with("look="):
			looks = Array(a.substr(5).split(","))
		elif a.begins_with("fit="):
			fits = Array(a.substr(4).split(","))
		elif a.begins_with("out="):
			out = a.substr(4)
			DirAccess.make_dir_recursive_absolute(out)
		elif a == "shots":
			shots = true
		elif a == "bare": # without the quilt
			bare = true
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	await wait(2)
	main.new_life()
	main.st.s.loft = true
	var rooms := {}
	for id in main.city.doors:
		rooms[main.city.doors[id].room] = id
	for look in looks:
		main.set_look(look)
		for fit in fits:
			main.wear("fit:" + fit)
			for bed in beds:
				main.enter_room(rooms.get(BEDS[bed], bed))
				await wait(2)
				main.set_process(false)
				main.ui.visible = false
				await _try("%s-%s-%s" % [bed, look, fit], shots)
				main.set_process(true)
				main.leave_room()
				await wait(2)
	print("BEDS OK" if bad == 0 else "BEDS FAILED: %d" % bad)
	OS.kill(OS.get_process_id()) if shots else get_tree().quit(mini(bad, 1))

func _try(what: String, shots: bool) -> void:
	var bed: Dictionary = main.room.cabin
	for s in main.room.stations:
		if s.get("stage", {}).get("kind") == "bed":
			bed = s.stage
	var me: Node3D = main.player
	var at: Transform3D = bed.at
	var middle: float = bed.pillow + 1.11
	me.visible = true
	me.global_transform = at.translated_local(Vector3(bed.side, bed.top, middle))
	var body = me.bedtime(bed.edge - bed.side, bed.top)
	me.give(body, 0.0)
	me.sleep(true)
	for pose in ["back", "side"]:
		body.take(pose)
		for i in 60:
			me.animate(0.05, 0.0)
			bed.quilt.lie_over(me, middle, body.cover * me.scaled(), body.tucked, body.breath)
		_check(me, at, bed, what + "-" + pose)
		_legs(me, at, what + "-" + pose)
		bed.quilt.visible = not bare
		if shots:
			var near := what.begins_with("pod")
			for v in [["a", Vector3(1.0 if near else 1.8, 2.3, 1.0), Vector3(bed.side, 1.0, middle - 0.45)], ["b", Vector3(1.1 if near else 2.6, 1.6, middle - 0.9), Vector3(bed.side, 1.0, middle - 0.7)]]:
				main.cam.global_position = at * v[1]
				main.cam.look_at(at * v[2])
				RenderingServer.render_loop_enabled = true
				await wait(5)
				await shot("%s-%s-%s" % [what, pose, v[0]])
				RenderingServer.render_loop_enabled = false
	me.give(null, 0.0)
	me.sleep(false)

func _check(p: Node3D, at: Transform3D, bed: Dictionary, what: String) -> void:
	var parts := _where(p, at)
	var long: float = main.Interior.MATTRESS * 0.5
	for k in parts:
		var lo: Vector3 = parts[k].position
		var hi: Vector3 = parts[k].end
		if lo.z < -long or hi.z > long or absf(lo.x) > bed.edge or absf(hi.x) > bed.edge:
			_fail("%s: %s sticks out, x %.2f to %.2f, z %.2f to %.2f" % [what, k, lo.x, hi.x, lo.z, hi.z])
		if lo.y < bed.top - 0.14 and k != "trunk" or lo.y < bed.top - 0.2: # the tails of a coat may be under somebody
			_fail("%s: %s sinks %.2f into the bed" % [what, k, bed.top - lo.y])
	var head: AABB = parts.head
	if head.position.y < bed.top + 0.07 or head.position.y > bed.top + 0.24:
		_fail("%s: the head is not on the pillow, %.2f above the sheet" % [what, head.position.y - bed.top])
	if absf(head.get_center().x - bed.side) > 0.5 or absf(head.get_center().z - bed.pillow) > 0.25:
		_fail("%s: the head lies beside the pillow, at %.2f, %.2f" % [what, head.get_center().x, head.get_center().z])

## The legs lie against each other from the knees down, and neither goes through the other.
func _legs(p: Node3D, at: Transform3D, what: String) -> void:
	var sk: Skeleton3D = p._skeleton
	var inv := at.affine_inverse() * sk.global_transform
	var where := func(bone: String) -> Vector3: return inv * sk.get_bone_global_pose(sk.find_bone(bone)).origin
	for joint in {"Leg": "knees", "Foot": "ankles"}:
		var l: Vector3 = where.call("Left" + joint)
		var r: Vector3 = where.call("Right" + joint)
		var across := (l - r).normalized()
		var inner := [9.0, -9.0] # the innermost skin or cloth of the left leg, and of the right one
		_skin(p, at, func(bone: String, v: Vector3) -> void:
			if absf(v.z - (l.z + r.z) * 0.5) < 0.06:
				if bone.begins_with("Left") and _part(bone) in ["legs", "feet"]:
					inner[0] = minf(inner[0], across.dot(v - r))
				elif bone.begins_with("Right") and _part(bone) in ["legs", "feet"]:
					inner[1] = maxf(inner[1], across.dot(v - r)))
		var gap: float = inner[0] - inner[1]
		print("%s, %.2f m up: %.3f m between the %s, joints %.3f" % [what, l.y, gap, {"Leg": "knees", "Foot": "ankles"}[joint], l.distance_to(r)])
		if gap > 0.06 or gap < -0.03:
			_fail("%s: %.3f m between the %s" % [what, gap, {"Leg": "knees", "Foot": "ankles"}[joint]])

## The room that each part of the body takes up, seen from the bed.
func _where(p: Node3D, at: Transform3D) -> Dictionary:
	var parts := {}
	_skin(p, at, func(bone: String, v: Vector3) -> void:
		var part := _part(bone)
		parts[part] = parts[part].expand(v) if parts.has(part) else AABB(v, Vector3.ZERO))
	return parts

## Every fifth point of the body and its clothes, seen from the bed, with the bone that moves it most.
func _skin(p: Node3D, at: Transform3D, each_point: Callable) -> void:
	var sk: Skeleton3D = p._skeleton
	var inv := at.affine_inverse() * sk.global_transform
	for mesh: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null or not mesh.is_visible_in_tree():
			continue
		var moves: Array[Transform3D] = []
		var names := []
		for i in mesh.skin.get_bind_count():
			var bone: String = mesh.skin.get_bind_name(i)
			moves.append(inv * sk.get_bone_global_pose(sk.find_bone(bone)) * mesh.skin.get_bind_pose(i))
			names.append(bone)
		for i in mesh.mesh.get_surface_count():
			var m := mesh.get_surface_override_material(i)
			if m is ShaderMaterial or m is BaseMaterial3D and m.albedo_color.a == 0.0: # hanging cloth lies under the quilt
				continue
			var a := mesh.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var each: int = bones.size() / v.size()
			for k in range(0, v.size(), 5):
				var to := Vector3.ZERO
				var most := k * each
				for e in range(k * each, (k + 1) * each):
					if weights[e] > 0.0:
						to += weights[e] * (moves[bones[e]] * v[k])
						if weights[e] > weights[most]:
							most = e
				each_point.call(names[bones[most]], to)

static func _part(bone: String) -> String:
	for k in {"Hand": "hands", "Arm": "arms", "Leg": "legs", "Foot": "feet", "Toe": "feet", "Head": "head"}:
		if k in bone:
			return {"Hand": "hands", "Arm": "arms", "Leg": "legs", "Foot": "feet", "Toe": "feet", "Head": "head"}[k]
	return "trunk"

func _fail(why: String) -> void:
	bad += 1
	print("PROBLEM ", why)
