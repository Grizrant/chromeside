extends "res://tests/tour.gd"
## Acts out every scene in the game: all contacts, and everyone who serves the player in a room.
## godot --headless --fixed-fps 20 --path . res://tests/scenes.tscn
## In parts, to run side by side: -- part=a, part=b, part=rooms, part=cuts, part=evening; part=loft is only what the owner of the loft does
## Pictures: godot --fixed-fps 20 --path . res://tests/scenes.tscn -- film=jinx:gift,noodle:meal every=2 city out=/tmp/x
var bad := 0
var played := 0
var longest := 0.0
var filming := false
var body := ""
var every := 6
var city_too := false
var _n := 0
var dress := ""
var place := "bar"
var _calls := 0
var part := "" # a, b (half of the contacts each), rooms, cuts, evening; empty for everything
var owns := false # the loft

func _run() -> void:
	seed(4)
	var picks := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("film="):
			picks = Array(a.substr(5).split(","))
		elif a.begins_with("every="):
			every = int(a.substr(6))
		elif a.begins_with("part="):
			part = a.substr(5)
		elif a.begins_with("at="): # bar, lounge or revue
			place = a.substr(3)
		elif a.begins_with("wear="): # such as wear=fit:night+hair:twin
			dress = a.substr(5)
		elif a.begins_with("look="): # male or female
			body = a.substr(5)
		elif a == "city":
			city_too = true
		elif a.begins_with("out="):
			out = a.substr(4)
			DirAccess.make_dir_recursive_absolute(out)
	await wait(2)
	filming = not picks.is_empty()
	if picks:
		main.weather.apply_quality(1 if RenderingServer.get_current_rendering_method() == "forward_plus" else 0)
	main.new_life()
	if body:
		main.set_look(body)
	for thing in dress.split("+", false):
		main.wear(thing)
	# the test runs faster than the clock, so the clothes are loaded beforehand
	var closet := []
	for look in main.State.LOOKS if picks.is_empty() else {}:
		for fit in main.State.TOPS.keys() + main.State.LOWS.keys():
			var t0 := Time.get_ticks_msec()
			for file in main.Person.files(main.State.model({"look": look, "top": fit, "low": fit})):
				closet.append(load("res://assets/characters/%s.glb" % file))
			print("%s %s loads in %d ms" % [look, fit, Time.get_ticks_msec() - t0])
	main.ui.toast_panel.visible = false
	for c in main.contacts:
		if picks and not picks.any(func(p): return p.begins_with(c.data.id)):
			continue
		if part and part != ("a" if main.contacts.find(c) % 2 else "b"):
			continue
		await _contact(c, picks)
		if picks.is_empty() or picks.any(func(p): return p.begins_with(c.data.id + ":") and p.get_slice(":", 1) in LOVE):
			await _love(c, picks)
	if part in ["", "cuts"] and (picks.is_empty() or picks.any(func(p): return p.begins_with("door:"))):
		await _doors(picks)
	var ids: Array = main.City.PLACES.keys()
	var kinds := {}
	for id in main.city.doors:
		var kind: String = main.city.doors[id].room
		if not kinds.has(kind) or (picks.is_empty() and kinds[kind] < 3):
			kinds[kind] = kinds.get(kind, 0) + 1
			ids.append(id)
	for id in ids if part in ["", "rooms"] else []:
		var kind: String = id if main.City.PLACES.has(id) else main.city.doors[id].room
		if picks and not picks.any(func(p): return p.begins_with(kind)):
			continue
		await _room(id, kind, picks)
		if kind == "order": # the same hall, for whoever leads it
			main.venues._take_ladle()
			main.st.add_flock(41)
			await _room(id, kind, picks)
			for who in ["gus", "pip", "duke", "tilda"]:
				main.venues.Order.welcome(main.st.s, who)
			main.st.s.cult.parts = main.venues.Order.PARTS.keys()
			await _room(id + "/back", "cloister", picks)
	owns = true
	main.st.s.loft = true
	if part in ["", "rooms", "loft"] and (picks.is_empty() or picks.any(func(p): return p.begins_with("loft"))):
		for c in main.contacts.slice(0, 6): # enough people for a party
			main.st.s.rel[c.data.id] = 80.0
		main.st.s["party"] = 0
		await _room("loft", "loft", picks)
		await _at_home(picks)
	owns = false
	if part in ["", "rooms", "loft"] and picks.is_empty():
		await _moving_in()
	if part in ["", "rooms", "own"] and picks.is_empty():
		await _taking_over()
	for id in main.Districts.LIST if part in ["", "rooms"] else {}:
		if main.Districts.LIST[id].has("sight") and (picks.is_empty() or picks.has("sight:" + id)):
			await _sight(id)
	if part in ["", "rooms"]:
		for kind in ["food", "drink"]:
			if picks.is_empty() or picks.any(func(p): return p.begins_with("vend:" + kind)):
				await _vendor(kind, picks)
	if picks.is_empty() and part in ["", "cuts"]:
		await _cut_short()
		await _cut_home()
	if picks.is_empty() and part in ["", "evening"]:
		await _cut_evening()
	print("%d scenes, longest %.1f s, %d problems" % [played, longest, bad])
	print("SCENES OK" if bad == 0 else "SCENES FAILED")
	if picks:
		OS.kill(OS.get_process_id())
	get_tree().quit()

## Skipping a scene, and leaving in the middle of one, at every moment of it.
func _cut_short() -> void:
	for how in ["skip", "leave", "title"]:
		for frames in [1, 9, 22, 35, 50, 64, 80, 100, 125]:
			_ready_up()
			main.st.s.min = 22 * 60.0
			main.enter_room("noodle")
			main.player.global_position = main.room.stations[0].pos
			await wait(3)
			main.interact()
			if frames > 9:
				main.scenes.skip()
				await wait(3)
				main.ui._draw_sheet()
				for b in main.ui.sheet_box.get_children():
					if b is Button and b.text.begins_with("Synth"):
						b.pressed.emit()
						break
			var had: float = main.st.s.cr
			await wait(frames)
			match how:
				"skip":
					main.scenes.skip()
					await wait(3)
					if not main.ui.sheet_open() or main.scenes.active or main._shade.color.a > 0.0:
						_fail("skipped after %d frames: the menu is not back" % frames)
					if frames > 9 and main.st.s.cr >= had:
						_fail("skipped after %d frames: the choice was lost" % frames)
					main.ui.close_sheet()
				"leave":
					main.leave_room()
				"title":
					main.to_title()
					await wait(2)
					main.continue_life()
			await wait(4)
			if main.scenes.active or main.scenes.other or main.ui.sheet_open() or not main.ui.hud.visible:
				_fail("%s after %d frames: something is left of the scene" % [how, frames])

## A parcel handed over at every sort of address, and broken off at any moment. Pictures: film=door:gym,door:@Q
func _doors(picks: Array) -> void:
	var keys: Array = ["gym", "home", "noodle"] + main.Districts.LIST.keys().filter(func(id): return main.Districts.LIST[id].has("sight")).map(func(id): return "@" + id) + main.city.doors.keys().filter(func(id): return hash(id) % 12 == 0).map(func(id): return "#" + id)
	if picks:
		keys = picks.filter(func(p): return p.begins_with("door:")).map(func(p): return p.substr(5))
	for key in keys:
		_arrive(key)
		await wait(2)
		if not main.scenes.active:
			_fail("nobody comes to the door at " + key)
			continue
		var spot: Array = main.scenes._doorstep(key)
		if spot[0].distance_to(spot[1]) < 1.2 or main.city.blocked(spot[1].x, spot[1].z, 0.6):
			_fail("no room before the door at %s" % key)
		await _scene("parcel to " + key, picks.size() > 0)
		_gone("the parcel to " + key)
		if int(main.st.s.cr) != 90050 or not main.ui.toast_panel.visible:
			_fail("the parcel to %s is not paid" % key)
	for how in ["skip", "leave", "title"] if picks.is_empty() else []:
		for frames in [1, 5, 9, 14, 20, 30, 38, 45, 52, 60, 75, 90, 105]:
			_arrive("gym")
			await wait(frames)
			match how:
				"skip": main.scenes.skip()
				"leave": main.scenes.part(false)
				"title":
					main.to_title()
					await wait(2)
					main.continue_life()
			await wait(4)
			_gone("%s after %d frames of a parcel" % [how, frames])
			if int(main.st.s.cr) != 90050:
				_fail("%s after %d frames: the parcel is not paid" % [how, frames])

func _arrive(key: String) -> void:
	_ready_up()
	var door: Vector3 = main.City.door(key)
	main.player.position = main.city.free_spot(door + Vector3(1.0, 0, 1.6))
	main._focus = main.player.position
	main.st.s.job = {"to": key, "left": 20.0, "pay": 50}

func _gone(what: String) -> void:
	if main.scenes.active or main.scenes.other or main.scenes._client or main._shade.color.a > 0.0 or main.player._load:
		_fail(what + ": something is left of the scene")
	if main.city.blocked(main.player.position.x, main.player.position.z, 0.6):
		_fail(what + ": the player is stuck")

## The same for a night and a shower at home, which put the player somewhere else and change their clothes.
func _cut_home() -> void:
	for label in ["Sleep 8", "Vapor"]:
		for how in ["skip", "leave", "title"]:
			for frames in [3, 12, 40, 90, 160, 250, 330]:
				_ready_up()
				main.st.s.min = 22 * 60.0
				main.enter_room("home")
				for s in main.room.stations:
					if s.picks.any(func(p): return label.begins_with(p.left(5))):
						main.player.global_position = s.pos
				await wait(3)
				main.interact()
				await wait(2)
				var began := false
				for b in main.ui.sheet_box.get_children():
					if b is Button and b.text.begins_with(label):
						b.pressed.emit()
						began = true
						break
				if not began:
					_fail("%s: not on the menu" % label)
				await wait(frames)
				match how:
					"skip":
						main.scenes.skip()
						await wait(3)
						main.ui.close_sheet()
					"leave":
						main.leave_room()
					"title":
						main.to_title()
						await wait(2)
						main.continue_life()
				await wait(4)
				var what := "%s, %s after %d frames" % [label, how, frames]
				if main.scenes.active or main._shade.color.a > 0.0 or main.has_node("Censor"):
					_fail("%s: something is left of the scene" % what)
				if "|swim|" in main.player._model or main.player._rig or absf(main.player.global_position.y) > 0.3:
					_fail("%s: the player is not themselves" % what)
				if main.audio._shower and main.audio._shower.playing:
					_fail("%s: the water still runs" % what)

func _ready_up() -> void:
	main.st.s.cr = 90000
	main.st.s.min = 22 * 60.0 # beds are let till morning from the evening on
	for k in ["energy", "food", "fun", "social", "clean"]:
		main.st.s[k] = 90.0
	main.st.s.talked = {}
	main.st.s.job = {}
	if main.st.leads():
		main.st.s.cult.last = 0
	main.st.s.debt = 0
	main.st.s.loft = owns
	main.st.s.ware = {}
	main.st.s.min = (22 if main.room or not filming else 13) * 60.0

func _fail(text: String) -> void:
	bad += 1
	print("PROBLEM ", text)

func _contact(c: Dictionary, picks: Array) -> void:
	for bond in [0.0, 45.0, 80.0]:
		main.st.s.rel[c.data.id] = bond
		if picks and bond != 45.0:
			continue
		main.scenes._spoken.clear()
		var spot := Vector3.ZERO
		for i in 16: # stand somewhere near that is free
			var a := randf() * TAU
			spot = c.node.position + Vector3(sin(a), 0, cos(a)) * 3.2
			if not main.city.blocked(spot.x, spot.z, 0.7):
				break
		main.player.position = spot
		main._focus = spot
		main.yaw = randf() * TAU
		if picks and not city_too:
			main.city.visible = false
			main.traffic.visible = false
		await wait(3)
		_ready_up()
		if main.near.get("contact") != c.data:
			_fail("%s is not in reach" % c.data.n)
			continue
		main.interact()
		await _scene("%s hello, bond %d" % [c.data.n, bond], picks.is_empty() or picks.has(c.data.id + ":hello"))
		for label in ["Chat", "Give", "Hang"]:
			if picks and not picks.has("%s:%s" % [c.data.id, {"Chat": "chat", "Give": "gift", "Hang": "hang"}[label]]):
				continue
			if label == "Hang" and bond < 30.0:
				continue
			_ready_up()
			await _choose(label, "%s %s, bond %d" % [c.data.n, label, bond])
		_leave(c.data.n)
		await wait(40)

const LOVE := ["flirt", "askout", "hug", "kiss", "stroll", "partways", "out", "round", "stories", "dance", "hands", "watch", "flirt2", "askout2", "kiss2", "goodnight"]

func _step(c: Dictionary, picks: Array, key: String, label: String) -> void:
	_ready_up()
	main.st.s.rel[c.data.id] = 80.0
	var shoot: bool = picks.is_empty() or picks.has(c.data.id + ":" + key)
	await _choose(label, "%s %s" % [c.data.n, key], shoot)

func _open_contact(c: Dictionary) -> void:
	main.ui.close_sheet()
	for i in 32:
		var a := i * TAU / 16.0
		var spot: Vector3 = c.node.position + Vector3(sin(a), 0, cos(a)) * (3.0 if i < 16 else 2.2)
		if not main.city.blocked(spot.x, spot.z, 0.7):
			main.player.position = spot
			break
	main._focus = main.player.position
	await wait(3)
	_ready_up()
	main.st.s.rel[c.data.id] = 80.0
	main.interact()
	await _scene("%s hello" % c.data.n, false)

## A whole romance on the street, and two evenings out: one from the street, one called from inside a bar.
func _love(c: Dictionary, picks: Array) -> void:
	var st = main.st
	st.s.love = {}
	st.s["with"] = ""
	await _open_contact(c)
	for i in 4:
		await _step(c, picks if i == 0 else ["-"], "flirt", "Flirt")
	await _step(c, picks, "hug", "Hug")
	await _step(c, picks, "askout", "Ask ")
	if st.partner() != c.data.id:
		_fail("%s did not become a partner" % c.data.n)
	await _step(c, picks, "kiss", "Kiss")
	await _step(c, picks, "stroll", "Hang")
	for kind in ["bar", "lounge", "revue"]:
		if picks and kind != place:
			continue
		if main.room:
			main.leave_room()
			await wait(4)
			await _open_contact(c)
		var door: String = main.nearest(kind)
		_ready_up()
		main.ui.open_sheet(main.venues.places.bind(c.data))
		await _step(c, picks, "out", main.venues.OUT[kind][0])
		if main.room == null or main.room.kind != kind or main.room_id != door or not main.player.seated:
			_fail("%s: not sitting in the %s" % [c.data.n, kind])
			return
		for step in [["round", "Another"], ["stories", "Swap"], ["dance", "Dance"], ["hands", "Hold"], ["kiss2", "Kiss"]]:
			await _step(c, picks, step[0], step[1])
			if not main.player.seated or main.player.global_position.distance_to(main.room.booth.seats[0].origin) > 0.05:
				_fail("%s: not back on the bench after %s" % [c.data.n, step[0]])
		if kind == "revue":
			await _step(c, picks, "watch", "Watch the show")
		var guest: Node3D = main.scenes.other
		for p in [main.player, guest]:
			if p.bone("Head").y - p.global_position.y > p.height() * 0.75:
				_fail("%s: someone stands on the bench" % c.data.n)
		await _step(c, picks, "goodnight", "Call it")
		_evening_over("%s in the %s" % [c.data.n, kind])
		await wait(400)
		if is_instance_valid(guest):
			_fail("%s never leaves the %s" % [c.data.n, kind])
	# from inside, with someone who is only a friend yet
	st.s.love = {}
	st.s["with"] = ""
	await _call_from_bar()
	await _step(c, ["-"], "out", c.data.n)
	if not main.player.seated:
		_fail("%s did not come to the bar" % c.data.n)
	for i in 4:
		main.venues._had = []
		await _step(c, picks if i == 0 else ["-"], "flirt2", "Flirt")
	await _step(c, picks, "askout2", "Ask ")
	if st.partner() != c.data.id:
		_fail("%s did not become a partner at the bar" % c.data.n)
	main.leave_room()
	_evening_over(c.data.n + " left behind")
	await wait(4)
	await _open_contact(c)
	await _choose("Break up", "", false, true)
	await _step(c, picks, "partways", "Yes")
	if st.partner() != "" or st.spark(c.data.id) > 0.0:
		_fail("%s is still a partner" % c.data.n)
	main.ui.close_sheet()
	await wait(4)

## Walks up to the bartender, as a player would, and asks for the list of people to call.
func _call_from_bar() -> void:
	_calls += 1
	for s in main.room.stations:
		if s.label.begins_with("Order" if main.room.kind != "revue" or _calls % 2 else "Take"):
			main.player.global_position = s.pos
			main._focus = s.pos
	await wait(3)
	_ready_up()
	main.interact()
	main.scenes.skip()
	await _scene("bar hello", false)
	await _choose("Call someone", "", false, true)
	await wait(2)

func _evening_over(what: String) -> void:
	if main.scenes.active or main.scenes.other or main.scenes.stage or main.player.seated or main.ui.sheet_open():
		_fail(what + ": something is left of the evening")
	if main.player.global_position.y != 0.0 or main._shade.color.a > 0.0:
		_fail(what + ": the player did not get up")
	if main.blocked_for(main.player, main.player.global_position):
		_fail(what + ": the player is stuck")

## Leaving, quitting to the title and closing the menu at every moment of an evening out.
func _cut_evening() -> void:
	var c: Dictionary = main.contacts[0]
	main.st.s["with"] = c.data.id
	for how in ["skip", "leave", "title", "close"]:
		for step in ["", "Another", "Dance", "Kiss", "Call it"]:
			for frames in [1, 12, 25, 40, 60, 90]:
				_ready_up()
				main.st.s.rel[c.data.id] = 80.0
				if main.room == null or main.room.kind != "bar":
					main.enter_room(main.nearest("bar"))
				await _call_from_bar()
				await _choose(c.data.n, "", false, true)
				if step:
					main.scenes.skip()
					await wait(4)
					await _choose(step, "", false, true)
				await wait(frames)
				match how:
					"skip":
						main.scenes.skip()
						await wait(4)
						if main.scenes.active or main._shade.color.a > 0.0 or (step != "Call it" and not main.ui.sheet_open()):
							_fail("evening %s skipped after %d frames: the menu is not back" % [step, frames])
						main.ui.close_sheet()
					"leave":
						main.leave_room()
					"title":
						main.to_title()
						await wait(2)
						main.continue_life()
					"close":
						main.ui.close_sheet()
				await wait(4)
				if how == "close" and main.scenes.active:
					continue
				_evening_over("evening %s, %s after %d frames" % [step, how, frames])
				main.scenes.part(false)
	if main.room:
		main.leave_room()

## An evening in the loft, called from the hall with a partner and invited from the street with a friend.
func _at_home(picks: Array) -> void:
	var st = main.st
	for i in 2:
		var c: Dictionary = main.contacts[i]
		if picks and not picks.any(func(p): return p.begins_with("loft:" + ["partner", "friend"][i])):
			continue
		st.s["with"] = c.data.id if i == 0 else ""
		if i == 0:
			main.enter_room("loft")
			for s in main.room.stations:
				if s.label.begins_with("Call"):
					main.player.global_position = s.pos
			await wait(3)
			_ready_up()
			main.interact()
			await _choose("Invite", "", false, true)
			await wait(2)
			await _step(c, ["-"], "out", c.data.n)
		else:
			main.leave_room()
			await wait(4)
			await _open_contact(c)
			await _step(c, ["-"], "out", "Invite")
		if main.room == null or main.room.kind != "loft" or not main.player.seated:
			_fail("%s: not on the sofa in the loft" % c.data.n)
			return
		for step in ["Another", "Swap", "Dance", "Play pool", "Cook dinner", "Look at"] + (["Hold", "Kiss"] if i == 0 else ["Flirt"]):
			_ready_up()
			await _choose(step, "loft, %s, %s" % [c.data.n, step], picks.is_empty() or step in ["Play pool", "Cook dinner", "Look at"])
			if not main.player.seated or main.player.global_position.distance_to(main.room.booth.seats[0].origin) > 0.05 or not main.scenes.other.seated:
				_fail("%s: not back on the sofa after %s" % [c.data.n, step])
		await _choose("Call it", "loft goodnight", false)
		_evening_over("%s in the loft" % c.data.n)
	if picks:
		return
	# broken off at any moment
	var c: Dictionary = main.contacts[0]
	for how in ["skip", "leave", "title", "close"]:
		for step in ["Play pool", "Cook dinner", "Look at", "Play some pool", "Take a hot", "Look through", "Throw", "Put on", "Read", "Feed", "Put your", "Cook a"]:
			for frames in [2, 15, 40, 75, 130]:
				_ready_up()
				st.s["party"] = 0
				if main.room == null or main.room.kind != "loft":
					main.enter_room("loft")
				if step in ["Play pool", "Cook dinner", "Look at"]:
					main.scenes.stage = {"kind": "solo"}
					main.ui.open_sheet(main.venues.company.bind("loft"))
					await _choose(c.data.n, "", false, true)
					main.scenes.skip()
					await wait(4)
				else:
					for s in main.room.stations:
						if s.picks.any(func(p): return step.begins_with(p) or p.begins_with(step)):
							main.player.global_position = s.pos
					await wait(3)
					main.interact()
				await _choose(step, "", false, true)
				await wait(frames)
				var active: bool = main.scenes.active
				match how:
					"skip":
						main.scenes.skip()
						await wait(4)
						if active and not main.ui.sheet_open():
							_fail("loft %s skipped after %d frames: the menu is not back" % [step, frames])
						main.ui.close_sheet()
					"leave": main.leave_room()
					"title":
						main.to_title()
						await wait(2)
						main.continue_life()
					"close": main.ui.close_sheet()
				await wait(4)
				var what := "loft %s, %s after %d frames" % [step, how, frames]
				_evening_over(what)
				if main.has_node("Censor") or main.find_child("Scope", true, false) or main.cam.fov != main.FOV or "|swim|" in main.player._model:
					_fail(what + ": something is left behind")
				if main.room and main.room._people.any(func(p): return not p.has("going")):
					_fail(what + ": a guest stays behind")
				main.scenes.part(false)
	if main.room:
		main.leave_room()

## Buying the loft: too little money, then enough; afterwards the agent and the sign are gone, and it costs nothing any more.
func _moving_in() -> void:
	_ready_up()
	main.st.s.cr = 24999
	main.enter_room("loft")
	if main.venues.menu("loft").acts[0].why == "":
		_fail("the loft is sold too cheaply")
	if main.room._people.size() != 1:
		_fail("no agent in the loft")
	main.st.s.cr = 25010
	for s in main.room.stations:
		main.player.global_position = s.pos
	await wait(3)
	main.interact()
	await _scene("agent hello", false)
	await _choose("Buy the loft", "buying the loft", true)
	await wait(60)
	if not main.st.s.loft or int(main.st.s.cr) != 10:
		_fail("the loft was not bought for 25000")
	if main.room == null or main.room._people or main.room.stations.any(func(s): return "agent" in s.label) or main.room.stations.size() < 10:
		_fail("the agent is still there")
	if main.scenes.active or main.scenes.other or main.ui.sheet_open() or main._shade.color.a > 0.0 or main.blocked_for(main.player, main.player.global_position):
		_fail("moving in left something behind")
	main.leave_room()

## Every business, bought from whoever runs it, and then used by its owner for nothing.
func _taking_over() -> void:
	for kind in main.Business.LIST:
		main.st.s.erase("biz")
		for mine in [false, true]:
			_ready_up()
			main.enter_room(main.Business.LIST[kind].door)
			for s in main.room.stations:
				if s.picks == main.venues.WIRE_PICK: # tests/wire.gd does that one
					continue
				var label: String = main.venues.station(kind, s.picks).acts[0].label
				if label.begins_with("Buy the place") == mine or label.begins_with("Go through"):
					continue
				_ready_up()
				main.player.global_position = s.pos
				main._focus = s.pos
				await wait(3)
				main.interact()
				await _scene(kind + " hello", false)
				await _choose(label, "%s %s" % [kind, label], true)
				break
			await wait(70)
			if not main.st.owns(kind) or int(main.st.s.cr) != 90000 - (0 if mine else int(main.Business.LIST[kind].price)):
				_fail(kind + ": wrong price")
			if main.room == null or main.scenes.active or main.scenes.other and not mine or main._shade.color.a > 0.0 or main.blocked_for(main.player, main.player.global_position):
				_fail(kind + ": buying it left something behind")
			_leave(kind)
			main.leave_room()
	main.st.s.erase("biz")

## Everything in the wardrobe, chosen as the player would: a rail, then something on it.
func _wardrobe(where: String) -> void:
	var rails := {"fit": "Pick a whole", "top": "Change your top", "low": "Change your bottoms", "jk": "Change the colour of your top", "lc": "Change the colour of your bottoms"}
	for part in rails:
		for a in main.venues.rail(part).acts:
			if not a.has("scene"):
				continue
			var what: String = a.scene[1]
			if filming and not part in ["top", "low"]:
				continue
			main.ui.open_sheet(main.venues.wardrobe)
			await _choose(rails[part], "", false, true)
			await wait(1)
			if main.venues.rail(part).acts.any(func(b): return b.has("scene") and b.scene[1] == what and b.why):
				continue
			await _choose(a.label.trim_suffix("  ✔"), "%s %s" % [where, what])
			if State.worn(main.st.s, part) != what.get_slice(":", 1) if part != "fit" else State.worn(main.st.s, "low") != State.FITS[what.get_slice(":", 1)][3]:
				_fail("%s: %s is chosen but not worn" % [where, what])
			var pieces: Array = main.player._body.find_children("*", "MeshInstance3D", true, false)
			if pieces.size() < 3 or pieces.any(func(m): return m.get_node_or_null(m.skeleton) != main.player._skeleton or m.skin == null):
				_fail("%s: %s does not hang on the body" % [where, what])

const State := preload("res://scripts/state.gd")

func _sight(id: String) -> void:
	main.city.visible = true
	main.player.global_position = main.Districts.sight(id)
	main._focus = main.player.global_position
	await wait(30)
	if main.near.get("sight") != id:
		_fail("the sight in %s is not in reach" % id)
		return
	for a in main.venues.sight(id).acts:
		if not a.has("scene"):
			continue
		_ready_up()
		main.interact()
		await _choose(a.label, "sight %s %s" % [id, a.label])
	_leave("sight " + id)
	await wait(4)

## Everything a machine sells, from one machine of each kind. work.gd goes round all of them.
func _vendor(kind: String, picks: Array) -> void:
	main.city.visible = true
	for v in main.city.vendors:
		if v.kind != kind:
			continue
		main.player.global_position = v.pos
		main._focus = v.pos
		await wait(30)
		for a in main.venues.vending(kind).acts:
			if picks and not picks.any(func(p): return "vend:%s:%s" % [kind, a.scene[1]] == p or p == "vend:" + kind):
				continue
			_ready_up()
			if main.near.get("vendor") != v:
				_fail("the %s machine is not in reach" % kind)
				return
			main.interact()
			await _choose(a.label, "vending %s" % a.label)
			_leave("vending " + kind)
			await wait(4)
		return

func _room(id: String, kind: String, picks: Array) -> void:
	main.st.s.min = 22 * 60.0
	main.enter_room(id)
	for s in main.room.stations:
		if s.has("to"): # a door, see tests/order.gd
			continue
		var alone: bool = s.has("stage")
		var rails: bool = alone and s.stage.kind == "wardrobe"
		var room_menu: Dictionary = main.venues.station(kind, s.picks) if not rails else {"acts": [{"label": "", "why": "", "scene": ["wear"]}]}
		var acts: Array = room_menu.acts.filter(func(a): return a.has("scene"))
		if acts.is_empty():
			continue
		main.scenes._spoken.clear()
		main.player.global_position = s.pos
		main._focus = s.pos
		await wait(3)
		_ready_up()
		var start: Vector3 = main.player.global_position
		if main.room.server(s.pos) == null and not alone:
			_fail("%s: nobody near \"%s\"" % [id, s.label])
			continue
		main.interact()
		await _scene("%s (%s) hello" % [id, kind], picks.is_empty() or picks.has(kind + ":hello"))
		for a in acts:
			if picks and not picks.has("%s:%s" % [kind, a.scene[0]]):
				continue
			_ready_up()
			if a.why or a.scene[0] == "deal" and (kind == "loft" or picks.is_empty()): # see _moving_in and _taking_over
				continue
			if not main.ui.sheet_open():
				main.player.global_position = start
				await wait(2)
				main.interact()
				await _scene("again", false)
			if rails:
				await _wardrobe("%s (%s)" % [id, kind])
				continue
			await _choose(a.label, "%s (%s) %s" % [id, kind, a.label])
		_leave(id)
		if main.player.global_position.y != 0.0 or main._shade.color.a > 0.0:
			_fail("%s: the player did not come back from the bed" % id)
		if main.room.blocked(main.player.global_position, 0.5):
			_fail("%s: the player is stuck" % id)
		await wait(80)
		for p in main.room._people:
			if not p.dance and p.node.position.distance_to(p.home) > 0.2:
				_fail("%s: someone did not go back to their place" % id)
	main.leave_room()

func _leave(where: String) -> void:
	main.ui.close_sheet()
	if main.scenes.other or main.scenes.active:
		_fail("%s: still talking after leaving" % where)

## Presses the menu entry that starts with a label, as the mouse would.
func _choose(label: String, what: String, shoot := true, now := false) -> void:
	main.ui._draw_sheet()
	await wait(1)
	for b in main.ui.sheet_box.get_children():
		if b is Button and b.text.begins_with(label):
			if b.disabled:
				_fail("%s: cannot be chosen: %s" % [what, b.text])
				return
			b.pressed.emit()
			if not now:
				await _scene(what, shoot)
			return
	_fail("%s: \"%s\" is not in the menu" % [what, label])

func _scene(what: String, shoot: bool) -> void:
	var t := 0.0
	var closest := 9.0
	while main.scenes.active and t < 20.0:
		if main.ui.sheet_open():
			_fail("%s: the menu shows during the scene" % what)
		if "|swim|" in main.player._model and not main.has_node("Censor"):
			_fail("%s: undressed without the square" % what)
		var o = main.scenes.other
		if filming and every >= 8:
			# undrawn frames are quick; needs --fixed-fps, and rain is not right in these pictures
			RenderingServer.render_loop_enabled = shoot and int(round(t * 20)) % every in [0, every - 1, every - 2, every - 3]
		if o and main.player.doing() == "Handshake":
			closest = minf(closest, main.player.hand().distance_to(o.hand()))
		if filming and shoot and int(round(t * 20)) % every == 0:
			_n += 1
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [out, _n], 0.9)
		await wait(1)
		t += 0.05
	played += 1
	if "|swim|" in main.player._model:
		_fail("%s: still undressed" % what)
	longest = maxf(longest, t)
	if t >= 20.0:
		_fail("%s: never ends" % what)
	if closest < 9.0 and closest > 0.2:
		_fail("%s: hands miss each other by %.2f m" % [what, closest])
	await wait(2)
	for p in [main.player, main.scenes.other]:
		if p and is_instance_valid(p):
			for i in p._items.values():
				if i:
					_fail("%s: something is left in a hand" % what)
	print("  %-46s %.1f s" % [what, t])
