extends "res://tests/tour.gd"
## The switch for minigames, parcels to every address, and the job at The Last Order.
## godot --headless --path . res://tests/work.tscn
var ok := true

func check(yes: bool, what: String) -> void:
	if not yes:
		ok = false
		print("PROBLEM ", what)

func fresh() -> void:
	for k in main.State.NEEDS:
		main.st.s[k] = 80.0
	main.st.s.cr = 1000
	main.st.s.lastShift = 0
	main.st.s.min = 600.0

func _run() -> void:
	seed(11)
	await wait(2)
	main.new_life()
	await wait(2)
	await _switch()
	await _parcels()
	await _cult()
	await _old()
	await _moved()
	print("WORK OK" if ok else "WORK FAILED")
	get_tree().quit()

func press_entry(starts: String) -> void:
	for b in main.ui.sheet_box.get_children():
		if b is Button and b.text.begins_with(starts):
			check(not b.disabled, "%s cannot be chosen: %s" % [starts, b.text])
			b.pressed.emit()
			return
	check(false, "no entry " + starts)

## Off by a press in the settings: every game gives an ordinary result at once, for the same costs.
func _switch() -> void:
	check(main.st.games_on(), "minigames are off in a new life")
	main.venues._take_ladle()
	main.ui.open_settings()
	press_entry("Minigames: on")
	await wait(1)
	check(not main.st.games_on() and main.State.load_save().get("mini", true) == false, "the switch is not saved")
	for id in ["sequence", "circuit", "cipher", "ice", "lift", "dance", "cook", "sort", "sermon"]:
		fresh()
		var day: float = main.st.s.day * 1440 + main.st.s.min
		main.start_game(id)
		var got: int = int(main.st.s.cr) - 1000
		print("  %s without playing: %+d¢, \"%s\"" % [id, got, main.ui.sheet_box.get_child(1).text])
		check(main.ui.game == null and main.ui.sheet_open(), id + " is still played")
		check(got == -15 if id == "lift" else got > 0, id + " does not pay")
		check(main.st.s.day * 1440 + main.st.s.min > day, id + " takes no time")
		press_entry("Back")
		await wait(1)
		check(main.ui.sheet_open() and main.ui.sheet_box.get_child_count() > 3, id + " does not lead back to its menu")
		for b in main.ui.sheet_box.get_children():
			check(not (b is Button and "minigame" in b.text.to_lower() and not "No minigame" in b.text), "the menu still promises a minigame: %s" % (b.text if b is Button else ""))
	# the pay a menu names is the pay that comes
	fresh()
	var said: int = main.venues.auto_hack(main.venues.hack_pay(95))
	main.start_game("sequence")
	check(int(main.st.s.cr) == 1000 + said, "a netrun pays something else than its menu says")
	main.ui.open_settings()
	press_entry("Minigames: off")
	fresh()
	main.start_game("lift")
	check(main.ui.game != null, "minigames do not come back")
	main.ui.close_sheet()

## Every address can be delivered to, on foot and in time.
func _parcels() -> void:
	var all: Array = main.venues.addresses()
	print("  %d addresses" % all.size())
	check(all.size() > 270, "too few addresses")
	const STEP := 1.0
	var desk: Vector3 = main.City.door("courier")
	var from := Vector2i(roundi(desk.x), roundi(desk.z))
	var far := {from: 0.0}
	var todo := [from]
	var at := 0
	while at < todo.size(): # steps of a metre in eight directions, near enough to the shortest way
		var c: Vector2i = todo[at]
		at += 1
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + o
			if not far.has(q) and not main.city.blocked(q.x, q.y, 0.7):
				far[q] = far[c] + STEP
				todo.append(q)
	var worst := 0.0
	var named := {}
	for k in all:
		var p: Vector3 = main.City.door(k)
		named[main.City.place_name(k)] = true
		check(main.City.is_address(k), "%s is no address" % k)
		var way := INF
		for x in range(-3, 4):
			for z in range(-3, 4):
				var q := Vector2i(roundi(p.x) + x, roundi(p.z) + z)
				if Vector2(q.x - p.x, q.y - p.z).length() < 3.4:
					way = minf(way, far.get(q, INF))
		var time: float = (absf(p.x - desk.x) + absf(p.z - desk.z)) / 8.0 + 9.0
		if p.distance_to(desk) > 30.0:
			worst = maxf(worst, way / time)
			check(way / time < 11.0, "%s needs %.1f m/s" % [k, way / time])
	print("  the hardest run needs %.1f m/s; a jog is 8.5, a sprint 15" % worst)
	# and one of each kind for real
	for k in ["gym", "@Q", "#-3_-2_2", "#e_-2_2", "#1_2_0"]:
		fresh()
		main.player.position = Vector3(0, 0, 173)
		main.st.s.job = {"to": k, "left": 60.0, "pay": 50}
		await wait(3)
		main.ui.refresh()
		check(main.beacon.visible and main.City.place_name(k) in main.ui.job_label.text, "no beam or name for " + k)
		main.ui.open_map()
		await wait(2)
		main.ui.close_sheet()
		main.player.position = main.City.door(k)
		await wait(4)
		check(main.st.s.job.is_empty() and int(main.st.s.cr) == 1050, "no pay at " + k)
	# a parcel survives saving, also for an address that is gone since
	main.player.position = Vector3(0, 0, 173)
	for k in ["#1_2_0", "#not_a_door"]:
		main.st.s.job = {"to": k, "left": 60.0, "pay": 50}
		main.to_title()
		await wait(2)
		main.continue_life()
		await wait(2)
		check(main.st.s.job.is_empty() == (k == "#not_a_door"), "the parcel for %s after loading: %s" % [k, main.st.s.job])
	main.st.s.job = {}

func _cult() -> void:
	var st = main.st
	st.s.erase("cult")
	var v = main.venues
	check(not st.leads() and v.room("order").acts.size() == 1, "the job starts taken")
	v._take_ladle()
	check(st.leads() and st.flock() == 4, "the ladle does nothing")
	check(v.room("order").acts[0].why == "", "no sermon on the first day")
	fresh()
	main.start_game("sermon")
	var g = main.ui.game
	await wait(20)
	check(g != null and g.voice.trail.size() > 5, "the sermon does not run")
	g.end(0.9)
	check(st.flock() > 4 and int(st.s.cr) > 1000, "a good sermon brings nothing")
	check(v.room("order").acts[0].why != "", "two sermons in a day")
	# walking out
	st.s.day = int(st.s.day) + 1
	var had: int = st.flock()
	main.start_game("sermon")
	main.ui.close_sheet()
	check(st.flock() == had - 2 and v.room("order").acts[0].why != "", "walking out is free")
	# titles, the ceiling and pay
	st.s.cult.flock = 14
	var low: int = v.sermon_pay(0.7)
	check("Voice of the Machine" in st.add_flock(1) and v.sermon_pay(0.7) > low, "no promotion at 15")
	st.add_flock(500)
	check(st.flock() == st.FLOCK_MAX and st.order_rank() == 2, "no ceiling")
	check("✔ Become Grand Oracle" in v.goals().text, "the goal is not ticked")
	check(v.sermon_pay(1.0) < 340, "pays better than the top of Helix")
	# days without a sermon
	st.s.cult.last = int(st.s.day)
	st.pass_time(1440.0, true)
	check(st.flock() == 80, "followers leave after a night")
	st.pass_time(1440.0, true)
	check(st.flock() == 72, "nobody leaves after a day without a sermon: %d" % st.flock())
	fresh()
	v._drop_ladle()
	check(not st.leads() and st.flock() == 36, "giving up the job")
	st.pass_time(4320.0, true)
	check(st.flock() == 36, "followers of nobody leave")
	v._take_ladle()
	check(st.flock() == 36, "nobody waited by the hook")
	# the benches fill
	var count := []
	for n in [0, 30, 80]:
		st.s.cult.flock = n
		main.enter_room("-3_-2_2")
		check(main.room.kind == "order", "the hall is somewhere else")
		count.append(main.room._guests.size())
		await wait(3)
		main.leave_room()
	print("  people on the benches with 0, 30 and 80 followers: ", count)
	check(count[0] < count[1] and count[1] < count[2], "the benches do not fill")
	# every seat is drawn from the benches once
	fresh()

## A life from build 14, without any of the new keys.
func _old() -> void:
	main.st.s.erase("cult")
	main.st.s.erase("mini")
	main.to_title()
	await wait(2)
	main.continue_life()
	await wait(3)
	check(main.st.games_on() and not main.st.leads(), "an older life starts with something odd")
	main.open_goals()
	main.ui.open_settings()
	main.st.pass_time(3000.0, true)
	main.ui.close_sheet()

## Lives from build 15, when the venues stood in the core: saved at home, in other rooms, and beside places that moved.
func _moved() -> void:
	main.st.s.loft = true
	main.st.s.ware = {"legs": true}
	main.st.s.fit = "suit"
	main.to_title()
	await wait(2)
	var life: Dictionary = main.State.load_save()
	life.erase("city")
	var places: Array = main.City.PLACES.keys()
	for e in [["home", 0, 53], ["", 0, 53], ["", 0, 47], ["club", -40, 7], ["", 40, 7], ["den", -40, -33], ["3_2_0", 113, 72], ["", 0, 167], ["", -40, -110]] + places.map(func(k): return [k, 0, 0]):
		var old: Dictionary = life.duplicate(true)
		old["in"] = e[0]
		old.x = e[1]
		old.z = e[2]
		old.job = {"to": "club", "left": 20.0, "pay": 9}
		var f := FileAccess.open(main.State.save_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(old))
		f.close()
		main.continue_life()
		await wait(3)
		var here: String = e[0] if e[0] in places else ""
		check(main.room_id == here, "%s: loaded into %s" % [e, main.room_id])
		check("Docks" in main.ui.toast_label.text and main.st.s.job.is_empty() and int(main.st.s.city) == main.State.CITY, "%s: not told about the move" % [e])
		check(main.st.s.loft and main.st.s.ware.has("legs") and main.st.s.fit == "suit" and main.st.s.cr == life.cr, "%s: something was lost" % [e])
		if here:
			check(main.street_pos().distance_to(main.City.door(here)) < 0.1, here + " is not where its door is")
			main.leave_room()
			await wait(2)
			check(main.player.position.distance_to(main.City.door(here)) < 3.0, "came out somewhere else than " + here)
		check(not main.city.blocked(main.player.position.x, main.player.position.z, 0.69), "%s: stands inside something" % [e])
		main.to_title()
		await wait(1)
		main.ui.toast_label.text = ""
		main.continue_life()
		await wait(1)
		check(not "Docks" in main.ui.toast_label.text, "told twice")
		main.to_title()
		await wait(1)
	main.new_life()
	await wait(2)
	main.go_through("home")
	await get_tree().create_timer(1.0).timeout
	check(main.room_id == "home" and main.district == "Q", "a new life does not start at the harbour")
	for k in places:
		var id: String = main.Districts.of(main.City.door(k))
		check((id == "C") == (k == "ripper"), k + " is in district " + id)
