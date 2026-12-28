extends SceneTree
## Every top over every bottom on both bodies: where they overlap, the one that is worn inside stays inside. Skirts and tails give
## way to the legs, and a coat and the skirt under it hang from the same bones, or they would come apart in motion.
## godot --headless --path . --script res://tests/fitting.gd
const Person := preload("res://scripts/character.gd")
const State := preload("res://scripts/state.gd")
const Fitting := preload("res://scripts/fitting.gd")
const AXIS := 48 # directions round the trunk
const ROW := 0.015
var bad := 0

func _init() -> void:
	await process_frame
	var slowest := 0
	var total := 0
	var count := 0
	for look in State.LOOKS:
		for low in State.LOWS:
			for top in State.TOPS:
				var model := State.model({"look": look, "top": top, "low": low, "hair": "buzz"})
				for file in Person.files(model):
					load("res://assets/characters/%s.glb" % file)
				var p = Person.new()
				root.add_child(p)
				var t0 := Time.get_ticks_msec()
				p.setup(model, Color.WHITE, Color.WHITE)
				var took := Time.get_ticks_msec() - t0
				slowest = maxi(slowest, took)
				total += took
				p.animate(0.05, 0.0)
				_look(p, "%s %s %s" % [look, top, low], look, top, low)
				p.free()
				count += 1
	print("%d outfits, dressing takes %d ms, at most %d" % [count, total / count, slowest])
	print("FITTING OK" if bad == 0 else "FITTING FAILED: %d" % bad)
	quit(mini(bad, 1))

func _look(p: Node3D, what: String, look: String, top: String, low: String) -> void:
	var skeleton: Skeleton3D = p._skeleton
	var hips := skeleton.get_bone_global_rest(skeleton.find_bone("Hips")).origin
	var upper := {} # by place: nearest and farthest from the middle
	var lower := {}
	var hang := [{}, {}] # the bones of hanging cloth, by place, of the bottom and the top
	for mesh: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var m := mesh.get_surface_override_material(i)
			if m == null or m is BaseMaterial3D and m.albedo_color.a == 0.0:
				continue
			var name_: String = mesh.mesh.surface_get_material(i).resource_name
			var is_low := name_ in Person.CLOTH and not _of_top(name_, look, top)
			var is_top := _of_top(name_, look, top)
			if not is_low and not is_top:
				continue
			var a := mesh.mesh.surface_get_arrays(i)
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var each: int = bones.size() / a[Mesh.ARRAY_VERTEX].size()
			if m is ShaderMaterial:
				if m.get_shader_parameter("legs") == null or m.get_shader_parameter("ahead") == null:
					_fail(what + ": %s does not know where the legs are" % name_)
				for k in a[Mesh.ARRAY_VERTEX].size():
					if a[Mesh.ARRAY_COLOR][k].a > 0.99:
						hang[int(is_top)][Vector3i((a[Mesh.ARRAY_VERTEX][k] / 0.02).round())] = mesh.skin.get_bind_name(bones[k * each])
			var used := {}
			for k in a[Mesh.ARRAY_INDEX]:
				used[k] = true
			for k in used:
				var v: Vector3 = a[Mesh.ARRAY_VERTEX][k]
				if absf(v.x) > 0.3 or mesh.skin.get_bind_name(bones[k * each]).contains("Arm") or mesh.skin.get_bind_name(bones[k * each]).contains("Hand"):
					continue
				var d := Vector2(v.x, v.z - hips.z)
				var c := Vector2i(int((d.angle() / TAU + 0.5) * AXIS) % AXIS, int(v.y / ROW))
				var into := upper if is_top else lower
				var known: Vector2 = into.get(c, Vector2(INF, 0.0))
				into[c] = Vector2(minf(known.x, d.length()), maxf(known.y, d.length()))
	if upper.is_empty() or lower.is_empty() and top != "coat": # which hides anything short
		_fail(what + ": something is gone")
	var inside := Fitting.tucked("player/%s_top_%s" % [look, top], "player/%s_low_%s" % [look, low])
	var both := 0
	var wrong := 0
	for c in upper:
		if lower.has(c):
			both += 1
			var poke: float = upper[c].y - lower[c].y if inside else lower[c].y - upper[c].y
			wrong += int(poke > 0.004)
	if both > 20 and wrong > 2 + both * 0.06:
		_fail(what + ": %d of %d places come through" % [wrong, both])
	var apart := 0
	var shared := 0
	for c in hang[1]:
		if hang[0].has(c) and absi(c.x) > 2:
			shared += 1
			apart += int(hang[0][c] != hang[1][c])
	if shared > 20 and apart > shared * 0.1:
		_fail(what + ": coat and skirt hang from different bones at %d of %d places" % [apart, shared])

var _names := {}

func _of_top(surface: String, look: String, top: String) -> bool:
	var key := "%s_top_%s" % [look, top]
	if not _names.has(key):
		var list := {}
		for file in Person.files(State.model({"look": look, "top": top, "low": "slim", "hair": "buzz"})):
			if "_top_" in file:
				var piece: Node = load("res://assets/characters/%s.glb" % file).instantiate()
				for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
					for i in mesh.mesh.get_surface_count():
						list[mesh.mesh.surface_get_material(i).resource_name] = true
				piece.free()
		for n in list.keys():
			if n.begins_with("Skin") or n.contains("loves") or n.contains("trap") or n.begins_with("Goggle") or n.begins_with("Headphone"):
				list.erase(n)
		_names[key] = list
	return _names[key].has(surface)

func _fail(why: String) -> void:
	bad += 1
	print("PROBLEM ", why)
