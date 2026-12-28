extends "res://tests/doors.gd"
## Every district through the real game loop: name, metro, the thing to do there, a parcel, people, the map, and saves.
## godot --path . res://tests/districts.tscn
const D = preload("res://scripts/districts.gd")

func stand(at: Vector3) -> void:
	main.scenes.part(false) # nobody at the door from the last delivery
	main.player.position = at
	main._focus = at
	main._vel = Vector3.ZERO
	for n in ["food", "energy", "clean", "fun", "social"]:
		main.st.s[n] = 80.0
	await wait(4)

## The locals: in their own district, reachable, and their perks change what things cost or give.
func _friends() -> void:
	var v = main.venues
	var price := func(kind: String) -> int: return int(v.room(kind).acts[0].label.get_slice("·", 1).to_int())
	main.st.s.rel = {}
	var before := {"bar": price.call("bar"), "hotel": price.call("hotel"), "farm": price.call("farm"), "shrine": price.call("shrine"), "shift": v.shift_pay()}
	var locals := {}
	for c in main.contacts:
		if not c.data.has("d"):
			continue
		var who: String = c.data.n
		locals[c.data.d] = who
		check(D.of(Vector3(c.data.x, 0, c.data.z)) == c.data.d, who + " lives in the wrong district")
		check(FileAccess.file_exists("res://assets/characters/%s.glb" % c.data.id) or ResourceLoader.exists("res://assets/characters/%s.glb" % c.data.id), who + " has no model")
		check(main.Scenes.THANKS.has(c.data.id) and c.data.lines.size() >= 3, who + " has too little to say")
		await stand(c.node.position + Vector3(0, 0, 2.0))
		check(main.near.get("contact") == c.data, "cannot talk to " + who)
		var told := ""
		for i in 9:
			main.st.s.talked = {}
			told = v._hang(c.data)
			if main.st.friend(c.data.id):
				break
		check(main.st.friend(c.data.id) and c.data.perk in told, who + " does not become a friend")
	check(locals.size() == D.LIST.size() - 1, "a district without a local")
	check("(7/7)" in v.goals().text, "the goal does not count locals")
	check(price.call("bar") < before.bar and price.call("hotel") < before.hotel, "Bruno's perk does nothing")
	check(price.call("farm") == 0 and price.call("shrine") == 0 and before.farm > 0 and before.shrine > 0, "Linden's or Sora's perk does nothing")
	check(v.shift_pay() > before.shift, "Iris's perk does nothing")
	main.st.s.food = 20.0
	v.room("shack").acts[0].run.call()
	check(main.st.s.food > 55.0, "Nan's perk does nothing")
	var money: int = main.st.s.cr
	v._scrap()
	check(int(main.st.s.cr) - money >= 20, "Ada's perk does nothing")
	money = main.st.s.cr
	for i in 20:
		v._fish()
	check(int(main.st.s.cr) - money >= 200, "Tomas's perk does nothing")

func _run() -> void:
	get_viewport().disable_3d = true
	Engine.max_fps = 60
	main.new_life()
	await wait(5)
	main.st.s.cr = 5000
	main.st.s["min"] = 1300.0
	check(main.district == "Q", "a new life starts at the harbour")
	check(main.venues.fare() > 0, "the metro is free too early")
	var ids: Array = D.LIST.keys()
	for n in ids.size():
		var from: String = ids[n]
		var to: String = ids[(n + 1) % ids.size()]
		await stand(D.metro(from))
		check(main.near.get("metro", "") == from, "no metro prompt in " + from)
		await press(KEY_E)
		check(main.ui.sheet_open(), "no metro menu in " + from)
		var menu: Dictionary = main.venues.metro(from)
		check(menu.acts.size() == ids.size() - 1, "metro lines missing in " + from)
		var line: Dictionary
		for a in menu.acts:
			if a.label.begins_with(D.LIST[to].n.capitalize()):
				line = a
		main.st.s.job = {"to": "gym", "left": 90.0, "pay": 10}
		check(main.venues.metro(from).acts[0].why != "", "a parcel got on the metro")
		main.st.s.job = {}
		var had: int = main.st.s.cr
		var fare: int = main.venues.fare()
		line.run.call()
		await door_done()
		check(main.district == to and main.st.s.seen.has(to), "the metro did not reach %s but %s" % [to, main.district])
		check(int(main.st.s.cr) == had - fare, "wrong fare to " + to)
		check(not main.city.blocked(main.player.position.x, main.player.position.z, 0.69), "came out inside something in " + to)
		if D.LIST[to].has("sight"):
			await stand(D.sight(to))
			check(main.near.get("sight", "") == to, "nothing to do in " + to)
			await press(KEY_E)
			check(main.ui.sheet_open(), "no menu at the sight in " + to)
			for a in main.venues.sight(to).acts:
				check(a.why == "" and a.run.call() is String, "%s does not work" % a.label)
			main.ui.close_sheet()
			await wait(2)
			had = main.st.s.cr
			await stand(D.metro(to) + Vector3(0, 0, 3))
			main.st.s.job = {"to": "@" + to, "left": 60.0, "pay": 77}
			await wait(12)
			check(main.beacon.visible and D.LIST[to].n.capitalize() in main.ui.job_label.text, "no beam for a parcel to " + to)
			await stand(main.City.door("@" + to))
			check(main.st.s.job.is_empty() and int(main.st.s.cr) == had + 77, "parcel not delivered in " + to)
		await wait(150)
		var close := 0
		for c in main.traffic.crowd:
			if c.node.position.distance_to(main.player.position) < 125.0:
				close += 1
			check(absf(c.node.position.x) < 181 and absf(c.node.position.z) < 181, "somebody walked off the map")
		print("  %s: %d walkers and %d groups near" % [D.LIST[to].n, close, main.traffic.groups.size()])
		check(close > 15, "the streets are empty in " + to)
		# the life can be saved and picked up again right here
		var spot: Vector3 = main.player.position
		main.to_title()
		await wait(3)
		main.continue_life()
		await wait(3)
		check(main.player.position.distance_to(spot) < 1.5, "a life saved in %s continues elsewhere" % to)
	check(main.venues.seen_all() and main.venues.fare() == 0, "no metro pass after seeing every district")
	check("(8/8)" in main.venues.goals().text, "the goal does not count districts")
	await press(KEY_N)
	check(main.ui.sheet_open(), "N does not open the map")
	await press(KEY_N)
	check(not main.ui.sheet_open(), "N does not close the map")
	# on foot: straight down each road that has a sign for the slums
	for x in [-20.0, -60.0, -100.0]:
		main.st.s.seen.erase("K")
		check("Left: The Slums" in main.venues.goals().text, "the goal does not name the district that is left")
		await stand(main.city.free_spot(Vector3(x, 0, 98)))
		check(main.district != "K", "the slums begin too early")
		main.yaw = PI
		main.player.rotation.y = 0.0
		var w := InputEventKey.new()
		w.keycode = KEY_W
		w.physical_keycode = KEY_W
		w.pressed = true
		Input.parse_input_event(w)
		for i in 60:
			await wait(5)
			if main.player.position.z > 128.0:
				break
		w = w.duplicate()
		w.pressed = false
		Input.parse_input_event(w)
		await wait(3)
		check(main.district == "K" and main.st.s.seen.has("K"), "walking south at %d does not reach the slums: %s" % [x, main.player.position])
	# courier work reaches every district
	var kinds := {}
	for k in 200:
		main.venues._take_job(k % 3)
		kinds[D.of(main.City.door(main.st.s.job.to))] = true
		check(main.st.s.job.left > 5 and main.st.s.job.pay > 20, "odd parcel")
	check(kinds.size() == D.LIST.size(), "parcels only go to %s" % [kinds.keys()])
	main.st.s.job = {}
	await _friends()
	# streets that were built over: a fifth of them, and lives saved there continue beside them
	var shut := D.SHUT_EAST.size() + D.SHUT_SOUTH.size()
	check(shut == 29, "%d streets built over instead of 29" % shut)
	for e in [[D.SHUT_EAST, Vector3(20, 0, 0)], [D.SHUT_SOUTH, Vector3(0, 0, 20)]]:
		for s in e[0]:
			var at: Vector3 = Vector3(s.x * 40, 0, s.y * 40) + e[1]
			check(D.shut(at.x, at.z), "%s does not count as built over" % at)
			main.st.s.erase("in")
			main.st.s.energy = 80.0 # nobody collapses on the way
			main.st.s.food = 80.0
			main.st.s.x = at.x
			main.st.s.z = at.z
			main._begin()
			await wait(2)
			var p: Vector3 = main.player.position
			check(not main.city.blocked(p.x, p.z, 0.69) and p.distance_to(at) < 17.0, "a life saved at %s continues at %s" % [at, p])
			await wait(40)
			for c in main.traffic.crowd:
				var q: Vector3 = c.node.position
				var j := Vector2(absf(q.x - at.x), absf(q.z - at.z))
				check(maxf(j.x, j.y) > 11.0 or c.busy, "somebody walks through the houses at %s" % q)
	# a life from before the city grew
	main.st.s.erase("seen")
	main._begin()
	await wait(4)
	check(main.st.s.seen.size() == 1, "older life without districts")
	print("DISTRICTS OK" if bad == 0 else "DISTRICTS FAILED")
	OS.kill(OS.get_process_id())
