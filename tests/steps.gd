extends SceneTree
## Feet stay on the ground when somebody stops and turns on the spot, and what is in the hand reaches the lips.
## godot --headless --fixed-fps 30 --path . --script res://tests/steps.gd
var ok := true

func check(yes: bool, what: String) -> void:
	if not yes:
		ok = false
		print("FAIL ", what)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var Person = load("res://scripts/character.gd")
	var Scenes = load("res://scripts/scenes.gd")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0, 2, 8)
	cam.make_current()
	for model in ["player/female|blouse|slim", "player/male|suit|suit", "jinx", "tomas", "crowd_m"]:
		var p = Person.new()
		root.add_child(p)
		p.setup(model, Color.WHITE, Color.WHITE)
		var dt := 1.0 / 30.0
		var speed := 0.0
		var last := {}
		var slid := 0.0
		var steps := 0
		for f in 150:
			var t := f * dt
			var want := 6.0 if t > 0.3 and t < 0.9 else 0.0
			speed = move_toward(speed, want, dt * 65.0)
			p.position.z += speed * dt
			if t > 2.0:
				p.rotation.y = lerp_angle(p.rotation.y, 2.2, 1.0 - exp(-dt * 9.0))
			p.animate(dt, speed)
			if t > 2.0 and p.stepped:
				steps += 1
			for side in ["Left", "Right"]:
				var at: Vector3 = p.bone(side + "Foot")
				if last.has(side) and t > 1.0 and at.y < 0.21 and last[side].y < 0.21:
					slid += Vector2(at.x - last[side].x, at.z - last[side].z).length()
				last[side] = at
		check(slid < 0.25, "%s: feet slide %.2f m when stopping and turning" % [model, slid])
		check(steps >= 2, "%s: turned round in %d steps" % [model, steps])
		p.rotation.y = 0.0
		var scenes = Scenes.new()
		for thing in ["glass", "can", "cup", "snack", "tomato", "tube", "bowl"]:
			for side in ["Right"] if thing != "bowl" else ["Left"]:
				var item: Node3D = scenes._thing(thing)
				p.hold(item, side)
				p.sip(0.6 if item.get_meta("grip") == "cup" else 0.0, side)
				for f in 60:
					p.animate(dt, 0.0)
				var edge: Vector3 = p.global_transform * (item.transform * item.get_meta("edge"))
				var gap: float = edge.distance_to(p._skeleton.global_transform * p._lips())
				check(gap < 0.09, "%s: the %s stops %.2f m from the lips" % [model, thing, gap])
				p.reach(null, side)
				p.hold(null, side).free()
				for f in 20:
					p.animate(dt, 0.0)
		p.free()
	# footsteps are 60% as loud as they were, on every surface, and nothing else changed with them
	var sound = load("res://scripts/audio.gd").new()
	root.add_child(sound)
	sound.build()
	for surface in ["stone", "road", "wet"]:
		var voice: AudioStreamPlayer = sound._voices[sound._next]
		sound.step(surface)
		check(voice.stream == sound._steps[surface] and absf(db_to_linear(voice.volume_db + 17.0) - 0.6) < 0.002, "footsteps on %s are not at 60%%" % surface)
	var tap: AudioStreamPlayer = sound._voices[sound._next]
	sound.tap("tap")
	check(tap.volume_db == -13.0, "another sound changed as well")
	print("STEPS OK" if ok else "STEPS FAILED")
	quit()
