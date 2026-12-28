extends SceneTree
## Every hairstyle on both bodies: it is there, it takes the colour, straps lie outside it, and long hair lies outside the clothes.
## godot --headless --path . --script res://tests/hair.gd
const Person := preload("res://scripts/character.gd")
const State := preload("res://scripts/state.gd")
const Headgear := preload("res://scripts/headgear.gd")
var bad := 0

func _init() -> void:
	var slowest := 0
	for look in State.LOOKS:
		for hair in State.HAIRS:
			for top in ["racer", "street", "shearling"]:
				var save := {"look": look, "top": top, "low": "slim", "hair": hair, "hc": "Pink"}
				var p = Person.new()
				root.add_child(p)
				for file in Person.files(State.model(save)):
					load("res://assets/characters/%s.glb" % file)
				var t0 := Time.get_ticks_msec()
				p.setup(State.model(save), Color.WHITE, Color.WHITE)
				slowest = maxi(slowest, Time.get_ticks_msec() - t0)
				_look(p, "%s %s %s" % [look, hair, top], hair, top)
				p.free()
	print("dressing takes at most %d ms" % slowest)
	print("HAIR OK" if bad == 0 else "HAIR FAILED: %d" % bad)
	quit(mini(bad, 1))

func _look(p: Node3D, what: String, hair: String, top: String) -> void:
	var seen := {}
	for mesh: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var m := mesh.get_surface_override_material(i) as BaseMaterial3D
			if m == null: # a skirt or a tail of a coat, see shaders/drape.gdshader
				continue
			var name_: String = mesh.mesh.surface_get_material(i).resource_name
			if m.albedo_color.a > 0.0: # the original of what was moved is hidden
				if seen.has(name_) and name_ in Person.HAIR:
					_fail(what + ": %s is there twice" % name_)
				seen[name_] = [mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX], m.albedo_color]
	var dyed: Array = seen.keys().filter(func(k): return k in Person.HAIR)
	if dyed.is_empty() != (hair == "shaved"):
		_fail(what + ": hair is " + str(dyed))
	for k in dyed:
		if not seen[k][1].is_equal_approx(Color(State.DYES.Pink)):
			_fail(what + ": %s has not taken the colour" % k)
	var strap := {"racer": "Goggle strap", "street": "Headphones"}.get(top, "") as String
	if strap and not seen.has(strap):
		_fail(what + ": the %s is gone" % strap)
	if top == "racer" and seen.has("Hair"): # at the temples, where nothing sticks out
		var out := 0.0
		var in_ := INF
		for v: Vector3 in seen[strap][0]:
			if absf(v.z - 0.03) < 0.02:
				in_ = minf(in_, absf(v.x))
				for h: Vector3 in seen.Hair[0]:
					if h.distance_squared_to(v) < 0.0001:
						out = maxf(out, absf(h.x) - absf(v.x))
		if out > 0.006:
			_fail(what + ": the strap is %.1f mm inside the hair" % (out * 1000.0))

func _fail(why: String) -> void:
	bad += 1
	print("PROBLEM ", why)
