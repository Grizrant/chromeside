extends "res://tests/tour.gd"
## Goes in and out through the real game loop: key press at the door, a spot inside, the way out, saving inside,
## an unknown room in the save, collapsing and quitting to the title from inside.
## godot --path . res://tests/doors.tscn
var bad := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("WRONG: ", what)

func press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await wait(2)

func door_done() -> void:
	await wait(3)
	var n := 0
	while main._moving and n < 400:
		n += 1
		await wait(1)
	await wait(4)

func _run() -> void:
	get_viewport().disable_3d = true
	Engine.max_fps = 60
	main.new_life()
	await wait(5)
	main.st.s.cr = 5000
	var places: Array = main.City.PLACES.keys()
	var picks: Array = places.duplicate()
	var kinds := {}
	for id in main.city.doors: # one of each kind
		if not kinds.has(main.city.doors[id].room):
			kinds[main.city.doors[id].room] = true
			picks.append(id)
	for id in picks:
		var at_: Vector3 = main.City.door(id) if id in places else main.city.doors[id].pos
		main.player.position = main.city.free_spot(at_)
		main._focus = main.player.position
		main.st.s.min = 1320.0
		for n in main.st.s.needs if main.st.s.has("needs") else []:
			main.st.s.needs[n] = 80.0
		for n in ["food", "energy", "clean", "fun", "social"]:
			if main.st.s.has(n):
				main.st.s[n] = 80.0
		await wait(3)
		await press(KEY_E)
		await door_done()
		check(main.room != null and main.room_id == id, "did not get into " + id)
		if main.room == null:
			continue
		check(not main.city.visible and main.weather.indoors, id + ": the city is still there")
		check(main.street_pos().distance_to(at_) < 4.0, id + ": lost track of the street")
		check(main.st.s["in"] == id and absf(main.st.s.x) < 190, id + ": saved wrong")
		for s in main.room.stations:
			var spot: Vector3 = s.pos
			for o in [Vector3.ZERO, Vector3(0, 0, 0.8), Vector3(0.8, 0, 0), Vector3(-0.8, 0, 0), Vector3(0, 0, -0.8)]:
				if not main.room.blocked(s.pos + o, 0.55):
					spot = s.pos + o
					break
			main.player.position = spot
			await wait(3)
			check(main.near.get("label", "") == s.label, "%s: no prompt at %s but %s" % [id, s.label, main.near.get("label", "")])
			await press(KEY_E)
			if main.scenes.active: # they are saying hello; E again skips it
				await press(KEY_E)
			if s.has("to"): # a door for the leader of The Last Order, see tests/order.gd
				check(main.room_id == id and "Staff only" in main.ui.toast_label.text, "%s: anybody gets through '%s'" % [id, s.label])
				continue
			check(main.ui.sheet_open(), "%s: nothing opens at %s" % [id, s.label])
			main.ui.close_sheet()
			await wait(2)
		main.player.position = main.Interior.SPOT + main.room.way_out - Vector3(0, 0, 0.3)
		await wait(3)
		await press(KEY_E)
		await door_done()
		check(main.room == null and main.city.visible and not main.weather.indoors, "did not get out of " + id)
		check(main.player.position.distance_to(at_) < 5.0, id + ": came out in the wrong place")
		check(not main.city.blocked(main.player.position.x, main.player.position.z, 0.69), id + ": came out inside something")
	# a life saved indoors continues there; one from another version falls back to the street
	main.enter_room("home")
	main.save()
	main.to_title()
	check(main.room == null, "title screen from inside")
	await wait(3)
	main.continue_life()
	await wait(3)
	check(main.room_id == "home", "did not wake up at home again")
	main.st.s["in"] = "no_such_room"
	main._begin()
	await wait(3)
	check(main.room == null and absf(main.player.position.x) < 190, "unknown room in the save")
	main.st.s.erase("in")
	main._begin()
	await wait(3)
	check(main.room == null, "save from before rooms existed")
	# keys walk the player around indoors without passing through the walls
	main.enter_room("corp")
	await wait(3)
	var from: Vector3 = main.player.position
	var e := InputEventKey.new()
	e.keycode = KEY_W
	e.physical_keycode = KEY_W
	e.pressed = true
	Input.parse_input_event(e)
	await wait(200)
	check(main.player.position.distance_to(from) > 1.0, "cannot walk indoors")
	check(not main.room.blocked(main.player.position, 0.5), "walked into the furniture")
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	for q in 4:
		main.set_quality(q)
		await wait(1)
		check(main.cam.environment == main.room.env, "lighting lost after changing quality")
	# passing out inside ends up at home, outside the room
	main.st.s.food = 0.0
	main.st.s.energy = 0.0
	await wait(5)
	check(main.room == null, "collapsed but still in the room")
	print("%d doors, %d problems" % [picks.size(), bad])
	print("DOORS OK" if bad == 0 else "DOORS FAILED")
	OS.kill(OS.get_process_id())
