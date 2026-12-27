extends "res://tests/tour.gd"
## Drives the real loop with key presses: speeds up, stops, does not pass through walls, thunder and settings work.
## godot --path . res://tests/walkabout.tscn
func hold(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = down
	Input.parse_input_event(e)

func _run() -> void:
	get_viewport().disable_3d = true
	Engine.max_fps = 60
	main.new_life()
	await wait(5)
	var from: Vector3 = main.player.position
	hold(KEY_W, true)
	await wait(3)
	var early: float = main._vel.length()
	await wait(25)
	var late: float = main._vel.length()
	hold(KEY_W, false)
	await wait(25)
	var stopped: float = main._vel.length()
	var moved: float = from.distance_to(main.player.position)
	print("speed %.1f then %.1f then %.1f, moved %.1f m" % [early, late, stopped, moved])
	var ok := early > 0.0 and early < late and late > 5.0 and stopped == 0.0 and moved > 1.0
	# walk north into the Home Pod for a while: must end outside its walls
	hold(KEY_W, true)
	await wait(150)
	hold(KEY_W, false)
	print("stopped at ", main.player.position, ", near ", main.near, ", ring ", main.city.near_ring)
	ok = ok and main.player.position.z > 163.0 and not main.city.blocked(main.player.position.x, main.player.position.z, 0.69)
	# an old save that stands inside today's dumpster
	var b: AABB = main.city.kit.blockers[0]
	main.st.s.x = b.get_center().x
	main.st.s.z = b.get_center().z
	main._spawn()
	ok = ok and not main.city.blocked(main.player.position.x, main.player.position.z, 0.7)
	main.weather._next_bolt = 0.0
	await wait(3)
	ok = ok and main.weather._flash > 0.0
	main.toggle_effects()
	main.weather._flash = 0.0
	main.weather._next_bolt = 0.0
	main.shake(1.0)
	await wait(3)
	ok = ok and main.weather._flash == 0.0 and main._shake == 0.0
	for q in 4:
		main.set_quality(q)
		await wait(1)
	# echo: open crossing against a back lane
	print("echo: crossing %.2f, lane %.2f" % [main.city.enclosure(Vector3(20, 0, 20)), main.city.enclosure(Vector3(-40, 0, 88))])
	ok = ok and main.city.enclosure(Vector3(-40, 0, 88)) > main.city.enclosure(Vector3(20, 0, 20))
	await wait(60)
	print("WALKABOUT OK" if ok else "WALKABOUT FAILED")
	OS.kill(OS.get_process_id())
