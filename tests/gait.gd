extends SceneTree
## Running clips: planted feet move with the ground, land close together, and the knees bend.
## godot --headless --path . --script res://tests/gait.gd
const Gait := preload("res://scripts/gait.gd")

func _init() -> void:
	await process_frame
	var ok := true
	for who in ["player/female_low_techwear", "player/male_low_techwear"]:
		var body: Node3D = load("res://assets/characters/%s.glb" % who).instantiate()
		root.add_child(body)
		var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
		var anim: AnimationPlayer = body.find_child("AnimationPlayer", true, false)
		var height := sk.get_bone_global_rest(sk.find_bone("HeadTop_End")).origin.y
		var at := func(bone: String) -> Vector3: return sk.get_bone_global_pose(sk.find_bone(bone)).origin
		for g: Dictionary in [Gait.JOG, Gait.RUN, Gait.SPRINT]:
			var clip := Gait.build(sk, anim.get_animation("Run"), g)
			var library := AnimationLibrary.new()
			library.add_animation("clip", clip)
			anim.add_animation_library("test", library)
			anim.play("test/clip")
			var slip := 0.0
			var apart := 0.0
			var bend := 0.0
			var last := 0.0
			for i in Gait.KEYS:
				anim.seek(g.time * i / Gait.KEYS, true)
				var z: float = at.call("LeftToeBase").z
				if i > 0 and float(i) / Gait.KEYS <= g.contact:
					slip = maxf(slip, absf((last - z) * Gait.KEYS / g.time / height / g.speed - 1.0))
				last = z
				apart += (at.call("LeftFoot").x - at.call("RightFoot").x) / Gait.KEYS
				var knee: Vector3 = at.call("LeftLeg")
				bend = maxf(bend, rad_to_deg((knee - at.call("LeftUpLeg")).angle_to(at.call("LeftFoot") - knee)))
			anim.stop()
			anim.remove_animation_library("test")
			var hips: float = at.call("LeftUpLeg").distance_to(at.call("RightUpLeg"))
			print("%s at %.1f: feet slip %.1f%%, land %.2f of hip width apart, knee bends %d degrees" % [who, g.speed, slip * 100, apart / hips, bend])
			ok = ok and slip < 0.05 and apart > 0.05 and apart < hips and bend > 90
		body.free()
	print("GAIT OK" if ok else "GAIT FAILED")
	quit(0 if ok else 1)
