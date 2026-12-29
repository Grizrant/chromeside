extends "res://tests/tour.gd"
## The switch for minigames, parcels to every address, and the job at The Last Order.
## godot --headless --path . res://tests/work.tscn
var ok := true

func check(yes: bool, what: String) -> void:
	if not yes:
		ok = false
		print("PROBLEM ", what)

func fresh() -> void:
	main.scenes.part(false) # nobody at the door from the last delivery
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
	await _instructions()
	await _switch()
	await _parcels()
	await _runs()
	await _machines()
	_nights()
	await _cult()
	await _businesses()
	await _old()
	await _moved()
	print("WORK OK" if ok else "WORK FAILED")
	get_tree().quit()

func press_entry(starts: String) -> void:
	for b in main.ui.sheet.find_children("*", "Button", true, false):
		if b is Button and b.text.begins_with(starts):
			check(not b.disabled, "%s cannot be chosen: %s" % [starts, b.text])
			b.pressed.emit()
			return
	check(false, "no entry " + starts)

## Off by a press in the settings: every game gives an ordinary result at once, for the same costs.
## Every game first says what to do. Until Start nothing is paid, no time passes and nothing runs.
func _instructions() -> void:
	main.venues._take_ladle()
	for id in ["sequence", "circuit", "cipher", "ice", "lift", "dance", "cook", "sort", "sermon", "cards:50", "liar:50", "cups:50", "rats:50"]:
		fresh()
		main.st.s.erase("den")
		main.ui.open_sheet(main.venues.goals)
		var before := JSON.stringify(main.st.s)
		var at: float = main.st.s.min
		main.start_game(id)
		await wait(40)
		var words := "\n".join(main.ui.sheet_box.get_children().filter(func(c): return c is Label).map(func(c): return c.text))
		check(main.ui.game == null and main.ui.sheet_open(), id + " does not wait")
		check(JSON.stringify(main.st.s) == before, id + " costs something before it starts")
		var g = main.ui.waiting.game
		check(g.how != "" and g.keys != "" and g.ends != "" and g.how in words and g.keys in words and g.ends in words, id + " does not explain itself: " + words)
		check(g.get_child_count() == 0, id + " is set up too early")
		press_entry("Back")
		await wait(1)
		check(not is_instance_valid(g) and main.ui.waiting.is_empty() and main.ui.sheet_open() and JSON.stringify(main.st.s) == before, id + ": going back leaves something")
		main.start_game(id)
		key(KEY_ESCAPE)
		await wait(1)
		check(not main.ui.sheet_open() and main.st.s.cr == 1000 and absf(main.st.s.min - at) < 1.0, id + ": Esc is not free") # the clock of the street runs again
		main.start_game(id)
		key(KEY_SPACE)
		await wait(1)
		check(main.ui.game != null and JSON.stringify(main.st.s) != before, id + " does not start with Space")
		main.ui.close_sheet()
		await wait(1)

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	main._unhandled_input(e)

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
		print("  %s without playing: %+d¢, \"%s\"" % [id, got, main.ui.said.text])
		check(main.ui.game == null and main.ui.sheet_open(), id + " is still played")
		check(got == -15 if id == "lift" else got > 0, id + " does not pay")
		check(main.st.s.day * 1440 + main.st.s.min > day, id + " takes no time")
		press_entry("Back")
		await wait(1)
		check(main.ui.sheet_open() and main.ui.sheet_box.get_child_count() > 1, id + " does not lead back to its menu")
		for b in main.ui.sheet_box.get_children():
			check(not (b is Button and "minigame" in b.text.to_lower() and not "No minigame" in b.text), "the menu still promises a minigame: %s" % (b.text if b is Button else ""))
	for id in ["cards:50", "liar:50", "cups:50", "rats:50"]:
		fresh()
		main.st.s.erase("den")
		main.start_game(id)
		print("  %s without playing: %+d¢" % [id, int(main.st.s.cr) - 1000])
		check(main.ui.game == null and main.ui.sheet_open(), id + " is still played")
		check(int(main.st.s.cr) - 1000 == main.st.ahead_today(), id + " is not in the book")
		press_entry("Back")
		await wait(1)
		check(main.ui.sheet_open() and main.ui.sheet_box.get_child_count() > 1, id + " does not lead back to its menu")
	# the pay a menu names is the pay that comes
	fresh()
	var said: int = main.venues.auto_hack(main.venues.hack_pay(95))
	main.start_game("sequence")
	check(int(main.st.s.cr) == 1000 + said, "a netrun pays something else than its menu says")
	main.ui.open_settings()
	press_entry("Minigames: off")
	fresh()
	main.start_game("lift")
	main.ui.begin_game()
	check(main.ui.game != null, "minigames do not come back")
	main.ui.close_sheet()
	# the den: too poor for a table, and too lucky for the house
	fresh()
	main.st.s.erase("den")
	main.st.s.cr = 60
	main.ui.open_sheet(main.venues.station.bind("bones", ["Liar"]))
	var on := func(): return main.ui.sheet_box.get_children().filter(func(b): return b is Button and b.text.begins_with("Liar") and not b.disabled).size()
	check(on.call() == 2, "a stake nobody can pay is on offer, or one that can be paid is not")
	press_entry("Liar")
	await wait(2)
	check(main.ui.game == null and int(main.st.s.cr) == 60, "the stake is gone before the game starts")
	main.ui.begin_game()
	check(main.ui.game != null and int(main.st.s.cr) == 50, "the first table does not open for 10¢")
	main.ui.close_sheet()
	main.st.s.cr = 5000
	main.st.count_bet(600)
	main.ui.open_sheet(main.venues.station.bind("bones", ["Liar"]))
	check(on.call() == 0, "the house never has enough")
	main.ui.close_sheet()
	main.st.s.erase("den")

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
		check(main.scenes.active and main.scenes._client != null, "nobody comes to the door at " + k)
		main.scenes.part(false)
		check(main.scenes._client == null and not main.scenes.active, "somebody is left at the door of " + k)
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

## Three kinds of run: each further and better paid than the last, together they reach every address.
func _runs() -> void:
	var v = main.venues
	# the longer runs open after 3 and 8 deliveries; a save from before the count starts at none
	main.st.s.erase("drops")
	fresh()
	for n in 9:
		var whys: Array = v.menu("courier").acts.map(func(a): return a.why)
		check(whys[0] == "" and (whys[1] == "") == (n >= 3) and (whys[2] == "") == (n >= 8), "after %d deliveries: %s" % [n, whys])
		if n < 3:
			check("%d more" % (3 - n) in whys[1], "does not say how many are left: " + whys[1])
		main.player.position = Vector3(0, 0, 173)
		main.st.s.job = {"to": "#1_2_0", "left": 60.0, "pay": 50}
		main.player.position = main.City.door("#1_2_0")
		await wait(4)
		main.scenes.part(false) # the message comes after the scene at the door
		check(int(main.st.s.drops) == n + 1, "the delivery does not count")
		check(("open to you" in main.ui.toast_label.text) == (n + 1 in [3, 8]), "after %d: %s" % [n + 1, main.ui.toast_label.text])
	main.enter_room("courier")
	await wait(2)
	var reached := {}
	var least := 0
	for tier in 3:
		fresh()
		main.ui.open_sheet(v.menu.bind("courier"))
		await wait(1)
		var offer: Dictionary = v.menu("courier").acts[tier]
		print("  %s: %s, %d addresses" % [offer.label, offer.info, v.run_addresses(tier).size()])
		check(offer.why == "" and offer.has("scene") == false and main.Scenes.pick(offer.label) == ["buy", "parcel"], offer.label + " cannot be taken")
		var low := 100000
		for i in 60:
			main.st.s.job = {}
			offer.run.call()
			var job: Dictionary = main.st.s.job
			var far: float = v._walk(job.to)
			check(far <= v.RUNS[tier].far and far > (v.RUNS[tier - 1].far if tier else 30.0), "%s goes %d m" % [offer.label, far])
			check(far / job.left < 8.0, "no time for %s" % job.to)
			low = mini(low, job.pay)
		check(low > least, offer.label + " pays no better")
		least = low
		for k in v.run_addresses(tier):
			reached[k] = true
		main.st.s.job = {}
		main.st.s.energy = v.RUNS[tier].energy - 1.0
		check(v.menu("courier").acts[tier].why != "", offer.label + " is open to somebody too tired")
	check(reached.size() >= v.addresses().size() - 4, "only %d addresses in reach" % reached.size())
	main.st.s.job = {}
	fresh()
	main.ui.close_sheet()
	main.leave_room()
	await wait(2)

## Food and drinks from the machines on the street: some in every district, all within reach.
func _machines() -> void:
	var there := {}
	for v in main.city.vendors:
		var id: String = main.Districts.of(v.pos)
		there[id + v.kind] = there.get(id + v.kind, 0) + 1
		fresh()
		main.player.position = v.pos
		await wait(2)
		check(main.near.get("vendor") == v, "the %s machine at %s cannot be used" % [v.kind, v.pos])
	print("  machines: %s" % there)
	for id in main.Districts.LIST:
		for kind in ["food", "drink"]:
			check(there.get(id + kind, 0) >= 3, "too few %s machines in %s" % [kind, id])
	for kind in ["food", "drink"]:
		for a in main.venues.vending(kind).acts:
			fresh()
			main.st.s.cr = 0
			check(main.venues.vending(kind).acts.all(func(b): return b.why != ""), "something is free at a machine")
			main.st.s.cr = 100
			for k in main.State.NEEDS:
				main.st.s[k] = 40.0
			a.run.call()
			check(int(main.st.s.cr) < 100, a.label + " costs nothing")
			check(main.st.s["food" if kind == "food" else ("fun" if "soda" in a.label else "energy")] > 41.0, a.label + " does nothing")
			check(a.has("scene"), a.label + " has no scene")

## Sleeping till morning ends at 7:00 from any evening or night, and longer nights rest more.
func _nights() -> void:
	main.st.s.loft = true
	for key in ["home", "loft", "capsules", "hotel"]:
		var rest := []
		for start in [18.0, 20.5, 22.0, 23.99, 0.0, 2.25, 5.0, 6.5]:
			fresh()
			main.st.s.debt = 0
			main.st.s.energy = 0.0
			main.st.s.min = start * 60.0
			var day: int = main.st.s.day
			var night: Array = main.venues.station(key, []).acts.filter(func(a): return "till morning" in a.label)
			check(night.size() == 1 and night[0].why == "" and night[0].has("scene"), "%s at %s: no night on offer" % [key, start])
			night[0].run.call()
			check(absf(main.st.s.min - 420.0) < 0.01, "%s at %s: up at %.1f" % [key, start, main.st.s.min / 60.0])
			check(int(main.st.s.day) == day + (1 if start > 12.0 else 0), "%s at %s: wrong day" % [key, start])
			check(rest.is_empty() or main.st.s.energy <= rest[-1], "%s at %s: a shorter night rests more" % [key, start])
			rest.append(snappedf(main.st.s.energy, 0.1))
			if start == 22.0:
				print("  %s, 22:00: %s, %s" % [key, night[0].label, night[0].info])
		check(rest[0] == 100.0 and rest[-1] < 10.0, "%s: %s" % [key, rest])
		for start in [7.0, 12.0, 17.5]:
			main.st.s.min = start * 60.0
			check(main.venues.station(key, []).acts.any(func(a): return "till morning" in a.label and a.why != ""), "%s at %s: a night by day" % [key, start])
	main.st.s.loft = false
	fresh()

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
	main.ui.begin_game()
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
	main.ui.begin_game()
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

## One business in every district: for sale, bought, paying at midnight whatever the owner does, and kept in the save.
func _businesses() -> void:
	var st = main.st
	var list: Dictionary = main.Business.LIST
	st.s.erase("biz") # as in a life from build 21
	st.s.loft = true # no rent in the sums
	st.s.debt = 0
	st.s.erase("cult")
	var where := {}
	for k in list:
		var b: Dictionary = list[k]
		check(main.city.doors.has(b.door) and main.city.doors[b.door].room == k and main.city.doors[b.door].sign == b.n, k + ": another door")
		check(main.Districts.of(main.city.doors[b.door].pos) == b.d, k + ": in another district")
		where[b.d] = true
		check(b.price / b.pay >= 15 and b.pay < 700, "%s pays for itself in %d days" % [k, b.price / b.pay])
	check(where.size() == main.Districts.LIST.size(), "a district without a business")
	fresh()
	st.pass_time(1440.0, true)
	check(int(st.s.cr) == 1000 and st.income() == 0, "money from nowhere")
	var paid := []
	var hear := func(t: String) -> void: paid.append(t)
	st.notice.connect(hear)
	var daily := 0
	for k in list:
		var b: Dictionary = list[k]
		fresh()
		st.s.cr = b.price - 1
		main.enter_room(b.door)
		await wait(2)
		check(main.city.notices[k][0].visible and not main.city.notices[k][1].visible, k + ": the sign outside")
		var desk: Dictionary = main.room.stations.filter(func(s): return "Buy the place" in s.picks)[0]
		var acts: Array = main.venues.station(k, desk.picks).acts
		check(acts.size() == 1 and acts[0].why != "" and acts[0].scene[0] == "deal", k + ": sold for too little")
		st.s.cr = b.price + 500
		main.venues.station(k, desk.picks).acts[0].run.call()
		check(st.owns(k) and int(st.s.cr) == 500, k + ": not sold")
		var n := 0
		while n < 300 and (n < 5 or main._moving):
			n += 1
			await wait(1)
		check(main.room != null and main.room.kind == k, k + ": out in the street after buying")
		acts = main.venues.station(k, desk.picks).acts
		check(acts.size() == 1 and acts[0].label.begins_with("Go through"), k + ": still for sale to its owner")
		var other: Array = main.room.stations.filter(func(s): return not "Buy the place" in s.picks and s.picks != main.venues.WIRE_PICK)
		acts = main.venues.station(k, other[0].picks).acts
		check(acts.size() == 1 and acts[0].why == "" and not "¢" in acts[0].label, k + ": the owner pays")
		var had := int(st.s.cr)
		acts[0].run.call()
		check(int(st.s.cr) == had, k + ": the owner paid")
		main.leave_room()
		check(main.city.notices[k][1].visible and not main.city.notices[k][0].visible, k + ": the sign outside stays")
		daily += b.pay
		check(st.income() == daily, k + ": income")
		fresh()
		paid.clear()
		st.pass_time(1440.0, true)
		check(int(st.s.cr) == 1000 + daily, k + ": wrong sum at midnight")
		check(paid.size() == 1 and "brought in" in paid[0], k + ": nobody says so: %s" % [paid])
	print("  all eight cost %d¢ and bring in %d¢ a day" % [list.values().reduce(func(a, b): return a + b.price, 0), daily])
	check("✔ Own the business of every district (8/8), 2,460¢ a day" in main.venues.goals().text, "the goal is not ticked")
	check(main.venues.holdings().text.count("✔") == 8, "the books are not complete")
	# rent, followers and takings on the same night come in one message
	st.s.loft = false
	main.venues._take_ladle()
	st.s.cult.flock = 20
	st.s.day = 3
	st.s.cult.last = 1
	paid.clear()
	st.pass_time(1440.0, true)
	check(paid.size() == 1 and "Rent" in paid[0] and "sermon" in paid[0] and "brought in" in paid[0], "messages push each other away: %s" % [paid])
	st.notice.disconnect(hear)
	# through a save and back
	var got := int(st.s.biz.water.got)
	main.to_title()
	await wait(2)
	main.continue_life()
	await wait(3)
	check(main.st.income() == daily and int(main.st.s.biz.water.got) == got and main.city.notices.tea[1].visible, "lost in the save")
	main.st.s.erase("biz")
	main.st.s.erase("cult")
	main.st.s.debt = 0
	fresh()
	# the lever pays now and then, and the house keeps the rest
	var won := 0
	for n in 400:
		main.st.s.cr = 100000
		main.venues._lever(20, 0.0, {})
		won += int(main.st.s.cr) - 100000
	print("  400 pulls of the lever: %+d¢" % won)
	check(won < 1500 and won > -5000, "the odds")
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
