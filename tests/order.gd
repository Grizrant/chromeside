extends "res://tests/tour.gd"
## The named members of The Last Order: winning them over in the street, the rooms behind the hall, errands, reports, and old saves.
## godot --headless --fixed-fps 30 --path . res://tests/order.tscn
## Pictures: godot --path . res://tests/order.tscn -- film out=/tmp/x  (and `rooms` to leave out the street)
const HALL := "-3_-2_2"
var ok := true
var Order
var said := []

func check(yes: bool, what: String) -> void:
	if not yes:
		ok = false
		print("PROBLEM ", what)

func _run() -> void:
	seed(11)
	await wait(2)
	Order = main.venues.Order
	main.new_life()
	if "film" in OS.get_cmdline_user_args():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("out="):
				out = a.substr(4)
				DirAccess.make_dir_recursive_absolute(out)
		await _film()
		OS.kill(OS.get_process_id())
		return
	main.st.notice.connect(func(t): said.append(t))
	_lists()
	await _recruits()
	await _rooms()
	await _errands()
	await _sister()
	await _saves()
	print("ORDER OK" if ok else "ORDER FAILED")
	get_tree().quit()

func press(starts: String) -> void:
	for b in main.ui.sheet_box.get_children():
		if b is Button and b.text.begins_with(starts):
			check(not b.disabled, starts + " cannot be chosen: " + b.text)
			b.pressed.emit()
			await wait(2)
			for i in 900: # the scene
				if not main.scenes.active and not main._moving:
					return
				await get_tree().process_frame
			check(false, "a scene never ends: " + starts)
			return
	check(false, "no entry " + starts)

func use() -> void:
	main.interact()
	await wait(2)
	for i in 900:
		if not main.scenes.active and not main._moving and (main.ui.sheet_open() or main.scenes.other == null):
			break
		await get_tree().process_frame
	await wait(2)

func stand(at: Vector3) -> void:
	main.player.position = at
	main._focus = at
	await wait(3)

func rested() -> void:
	main.st.s.energy = 90.0
	main.st.s.food = 90.0

## Every list makes sense by itself.
func _lists() -> void:
	var likes := {}
	for id in Order.PEOPLE:
		var p: Dictionary = Order.PEOPLE[id]
		likes[p.likes] = likes.get(p.likes, 0) + 1
		var sum := 0
		for k in Order.SKILLS:
			check(p.skill[k] in [1, 2, 3], "%s: %s" % [id, k])
			sum += p.skill[k]
		check(sum == 7, "%s is better than the others: %d" % [id, sum])
		check(not main.city.blocked(p.x, p.z, 1.2) and main.city.on_pavement(Vector3(p.x, 0, p.z)), "%s stands in the way" % id)
		for c in main.contacts:
			check(c.data.n != p.n and Vector3(c.data.x - p.x, 0, c.data.z - p.z).length() > 9.0, "%s and %s" % [id, c.data.n])
		for d in main.city.doors:
			check(main.city.doors[d].pos.distance_to(Vector3(p.x, 0, p.z)) > 4.5, "%s stands in a door" % id)
		check(p.model in main.Person.CROWD, id + ": no such model")
	check(likes.size() == 3, "one way of asking never works")
	check(Order.PEOPLE.size() == Order.ROOM[-1] and Order.ROOM[-1] <= main.Interior.HOMES.size(), "no room for everybody")
	var best := 0.0
	for m in Order.ERRANDS:
		var e: Dictionary = Order.ERRANDS[m]
		check(e.skill in Order.SKILLS and e.crew <= Order.ROOM[e.rank], m + ": cannot be done")
		best += e.pay - e.cost
	print("  all errands of a day bring at most %d¢ more than they cost" % best)
	check(best < 900, "errands pay better than anything else")

func _recruits() -> void:
	var st = main.st
	check(main.seekers.is_empty(), "somebody waits although nobody leads")
	main.enter_room(HALL)
	await stand(main.room.stations.filter(func(s): return s.has("to"))[0].pos)
	await use()
	check(main.room.kind == "order", "a stranger gets into the back rooms")
	main.venues._take_ladle()
	main.leave_room()
	check(main.seekers.size() == Order.PEOPLE.size(), "nobody to ask")
	var n := 0
	for id in Order.PEOPLE:
		st.s.cr = 500
		rested()
		var p: Dictionary = Order.PEOPLE[id]
		if n == 3 or n == 6: # full, until the next title
			check(main.venues.desk.recruit(id).acts.all(func(a): return a.why.begins_with("No room")), "no limit at %d" % n)
			st.s.cult.flock = [15, 40][n / 3 - 1]
		var c: Dictionary = main.seekers.filter(func(x): return x.data.id == id)[0]
		await stand(c.node.position + Vector3(0, 0, 2.0))
		check(main.near.has("seeker"), "%s cannot be talked to: %s" % [id, main.near.get("label", "")])
		var wrong: String = Order.PITCHES.keys().filter(func(k): return k != p.likes)[0]
		await use()
		check(main.ui.sheet_open(), id + ": no menu")
		await press(Order.PITCHES[wrong].label)
		check(not Order.has(st.s, id) and Order.asked_today(st.s, id), id + ": the wrong words work")
		check(main.venues.desk.recruit(id).acts.all(func(a): return a.why != ""), id + ": can be asked again on the same day")
		st.s.day = int(st.s.day) + 1
		st.s.cult.last = int(st.s.day)
		main.ui._draw_sheet()
		var had: int = st.flock()
		await press(Order.PITCHES[p.likes].label)
		check(Order.has(st.s, id) and st.flock() == had + 1, id + " does not join")
		check(main.venues.desk.recruit(id).acts.is_empty(), id + ": can join twice")
		main.ui.close_sheet()
		await wait(3)
		check(not main.near.has("seeker"), id + " still wants to be asked")
		n += 1
	main.enter_room(HALL)
	main.leave_room()
	check(main.seekers.is_empty(), "members still stand in the street")

func _rooms() -> void:
	var st = main.st
	main.enter_room(HALL)
	await stand(main.room.stations.filter(func(s): return s.has("to"))[0].pos)
	await use()
	await wait(20)
	var room = main.room
	check(room.kind == "cloister" and main.room_id == HALL + "/back", "the door does not lead to the back rooms")
	check(main.State.load_save()["in"] == HALL + "/back", "not in the save")
	var here: Array = room._people.filter(func(p): return p.has("member"))
	check(here.size() == Order.PEOPLE.size(), "%d members are home" % here.size())
	for p in here: # a word and an hour of practice with each of them
		rested()
		st.s.min = 600.0
		await stand(p.node.global_position + Vector3(0, 0, 1.6).rotated(Vector3.UP, p.yaw))
		check(main.near.get("member", {}).get("member", "") == p.member, "%s cannot be talked to but %s" % [p.member, main.near.get("label", "")])
		await use()
		await press("Have a word")
		await press("Practise")
		check(int(Order.member(st.s, p.member).xp) == 2, p.member + ": no practice points")
		check(main.venues.desk.member(p.member).acts[0].why != "" and main.venues.desk.member(p.member).acts[1].why != "", p.member + ": twice a day")
		main.ui.close_sheet()
		await wait(4)
	st.s.day = int(st.s.day) + 1
	st.s.cult.last = int(st.s.day)
	check(Order.stars(st.s, "pip") == 0, "a star too early")
	main.venues.desk._drill("pip")
	check(Order.stars(st.s, "pip") == 1, "no star after four points")
	# back through the hall
	await stand(room.SPOT + room.way_out)
	check(main.near.has("exit"), "no way back")
	await use()
	await wait(20)
	check(main.room.kind == "order" and main.room_id == HALL and not main.room.blocked(main.player.position, 0.5), "the way back does not lead to the hall")
	check(main.player.position.distance_to(main.room.SPOT + main.room.way_out) > 6.0, "back at the front door")

func _errands() -> void:
	var st = main.st
	main.enter_room(HALL + "/back")
	st.s.cr = 1000
	rested()
	st.s.min = 600.0
	await stand(main.room.stations.filter(func(s): return s.picks == ["board"])[0].pos)
	await use()
	check(main.ui.sheet_open(), "no errands")
	await press("Hand out paper hats")
	await press("Send ")
	check(Order.errands(st.s).size() == 1 and Order.away(st.s, Order.errands(st.s)[0].who[0]), "nobody goes")
	check(main.venues.desk.spot("board").acts[0].why == "They are on it", "twice at the same time")
	await press("Ask Helix")
	# somebody else instead of the last one picked
	var team: Array = main.venues.desk._team.duplicate()
	var other: String = Order.ready(st.s).filter(func(id): return not id in team)[0]
	await press("○ " + Order.PEOPLE[other].n)
	check(main.venues.desk._team == [team[0], other], "picking somebody else")
	await press("Send ")
	check(int(st.s.cr) == 960, "the errand is not paid: %d" % st.s.cr)
	await press("Run the great")
	await press("Send ")
	check(main.venues.desk.spot("board").acts.all(func(a): return a.why != ""), "a fourth errand")
	main.ui.close_sheet()
	var walking: Array = main.room._people.filter(func(p): return p.get("leaves", false))
	check(walking.size() == 6, "%d walk out" % walking.size())
	for i in 1200:
		if not main.room._people.any(func(p): return p.has("path")):
			break
		await get_tree().process_frame
	check(main.room._people.filter(func(p): return p.has("member")).size() == 4, "they did not leave")
	# home again, all of them, whatever the hour
	said.clear()
	st.pass_time(200.0)
	check(Order.reports(st.s).size() == 1 and said.size() == 1 and "back at The Last Order" in said[0], "no word of the first: %s" % [said])
	await wait(40)
	check(main.room._people.filter(func(p): return p.has("member")).size() == 5, "nobody walks in")
	st.pass_time(600.0, true)
	check(Order.reports(st.s).size() == 3 and Order.errands(st.s).is_empty(), "somebody got lost")
	st.s.cult.back[0].good = true
	st.s.cult.back[1].good = false
	st.s.cult.back[2].good = true
	var cr: int = st.s.cr
	var flock: int = st.flock()
	var sour: Array = st.s.cult.back[1].who
	main.st.s.energy = 90.0
	main.st.s.food = 90.0
	await stand(main.room.stations.filter(func(s): return s.picks == ["board"])[0].pos)
	await use()
	for k in 3:
		await press("Hear the report")
		await press("Back to the rail")
	var E: Dictionary = Order.ERRANDS
	check(int(st.s.cr) == cr + E.relay.pay and st.flock() == mini(st.FLOCK_MAX, flock + E.hats.flock + E.relay.flock), "wrong pay: %d, %d" % [st.s.cr - cr, st.flock() - flock])
	check(sour.all(func(id): return Order.sulks(st.s, id) and not id in Order.ready(st.s)), "nobody sulks")
	main.ui.close_sheet()
	await stand(main.room.stations.filter(func(s): return s.picks == ["pot"])[0].pos)
	await use()
	await press("Cook for everybody")
	check(sour.all(func(id): return not Order.sulks(st.s, id)), "still sulking after a meal")
	main.ui.close_sheet()
	# somebody goes home for good
	main.venues.desk._farewell("quill")
	main.ui.close_sheet()
	check(not Order.has(st.s, "quill") and Order.asked_today(st.s, "quill"), "Quill is still here")
	main.leave_room()
	check(main.seekers.size() == 1 and main.seekers[0].data.id == "quill", "Quill does not stand in the street again")
	# how it goes follows the odds
	for m in E:
		var won := 0
		var team2: Array = Order.best(st.s, m)
		var odds: float = Order.odds(st.s, m, team2)
		check(odds >= 0.1 and odds <= 0.95, m + ": odds")
		for k in 400:
			st.s.cult.out = [{"m": m, "who": team2, "until": Order.now(st.s), "odds": odds}]
			Order.come_home(st.s)
			won += int(st.s.cult.back.pop_back().good)
		print("  %s: %d in 100 with the best team, came out at %d" % [m, roundi(odds * 100), roundi(won / 4.0)])
		check(absf(won / 400.0 - odds) < 0.09, m + ": the odds lie")

func _sister() -> void:
	var st = main.st
	for k in Order.PARTS.size():
		check(not Order.whole(st.s), "whole too early")
		main.venues.desk.settle({"m": "part", "who": ["gus", "olga"], "good": true})
	check(Order.whole(st.s) and Order.missing(st.s) == "", "a part twice: %s" % [st.s.cult.parts])
	check(not main.venues.desk.spot("board").acts.any(func(a): return a.label.begins_with("Look for a part")), "looking for a seventh part")
	check("✔ Put the little Machine" in main.venues.goals().text, "the goal is not ticked")
	main.enter_room(HALL + "/back")
	st.s.food = 20.0
	await stand(main.room.stations.filter(func(s): return s.picks == ["parts"])[0].pos)
	await use()
	await press("Ask the little")
	check(st.s.food > 60.0 and main.venues.desk.spot("parts").acts[0].why != "", "no bowl, or two")
	main.ui.close_sheet()

## A life from build 29 that leads the hall, one that does not, and one that stopped leading.
func _saves() -> void:
	var st = main.st
	main.leave_room()
	st.s.cult = {"on": true, "flock": 33.0, "last": float(st.s.day)}
	st.s["in"] = ""
	st.save()
	main.to_title()
	await wait(2)
	main.continue_life()
	check(st.leads() and st.flock() == 33 and main.seekers.size() == 10, "an old leader is not one any more")
	Order.welcome(st.s, "gus")
	Order.send(st.s, "hats", ["gus"])
	main.enter_room(HALL + "/back")
	main.to_title()
	await wait(2)
	main.continue_life()
	check(main.room != null and main.room.kind == "cloister", "loaded somewhere else")
	check(Order.away(st.s, "gus") and main.room._people.is_empty(), "the errand is lost with the save")
	st.pass_time(200.0)
	check(Order.reports(st.s).size() == 1, "nobody comes home after loading")
	main.venues._drop_ladle()
	check(not st.leads() and Order.has(st.s, "gus") and st.flock() == 16, "giving the ladle back")
	check(not main.has_room(HALL + "/back"), "the back rooms stay open")
	main.leave_room()
	check(main.seekers.is_empty(), "people wait for nobody")
	st.save()
	main.to_title()
	await wait(2)
	main.continue_life()
	main.venues._take_ladle()
	check(Order.has(st.s, "gus") and st.flock() == 16, "the members did not wait")
	st.s.erase("cult")
	check(Order.crew(st.s).is_empty() and Order.come_home(st.s) == "" and "0/6" in main.venues.goals().text, "a life without the job")

# ---------- pictures ----------
func _look(n: String, at_: Vector3, turn: float, tilt := 0.3) -> void:
	main.player.position = main.Interior.SPOT + at_
	main.player.rotation.y = turn + PI
	main._focus = main.player.position
	main.yaw = turn
	main.pitch = tilt
	main.dist = 9.0
	await wait(7)
	await shot(n)

func _film() -> void:
	main.st.s.min = 22 * 60.0
	main.weather.apply_quality(1)
	main.st.s.cr = 500
	main.venues._take_ladle()
	main.st.add_flock(41)
	main.enter_room(HALL)
	main.ui.toast_panel.visible = false
	await _look("01-hall-door", Vector3(6.4, 0, -2.6), -0.25, 0.2)
	main.leave_room()
	for id in [] if "rooms" in OS.get_cmdline_user_args() else ["duke", "tilda"]:
		var c: Dictionary = main.seekers.filter(func(x): return x.data.id == id)[0]
		main.player.position = c.node.position + Vector3(0.5, 0, 2.2)
		main._focus = main.player.position
		main.yaw = 0.5
		await wait(12)
		main.interact()
		for i in 90:
			await wait(1)
			if main.ui.sheet_open():
				break
		await wait(12)
		await shot("02-street-" + id)
		main.ui.close_sheet()
	for id in Order.PEOPLE:
		Order.welcome(main.st.s, id)
	Order.practise(main.st.s, "pip", 5)
	main.st.s.cult.parts = ["chest", "pot"]
	main.enter_room(HALL + "/back")
	await _look("03-passage", Vector3(0, 0, 7.0), 0.0)
	await _look("04-kitchen", Vector3(-5.2, 0, 5.6), 0.95)
	await _look("05-kitchen-table", Vector3(-6.0, 0, 4.6), 2.5)
	await _look("06-dispatch", Vector3(6.2, 0, 7.6), -0.35)
	await _look("07-bunks", Vector3(-5.4, 0, -3.0), 0.6)
	await _look("08-little-machine", Vector3(7.6, 0, -4.2), 0.05, 0.2)
	main.st.s.cult.parts = Order.PARTS.keys()
	for p in Order.PARTS:
		main.room.add_part(p)
	await _look("09-whole", Vector3(7.6, 0, -5.4), 0.05, 0.1)
	await stand(main.room.stations.filter(func(s): return s.picks == ["board"])[0].pos)
	main.interact()
	await wait(20)
	await shot("10-errands")
	main.venues.desk._team = Order.best(main.st.s, "ladle")
	main.ui.open_sheet(main.venues.desk._choose.bind("ladle"))
	await wait(6)
	await shot("11-who-goes")
	main.venues.desk._send("ladle")
	main.ui.close_sheet()
	await wait(25)
	await shot("12-walking-out")
	if "stir" in OS.get_cmdline_user_args():
		out += "/again"
	for what in [["pot", "Cook", "13-stir", 60], ["parts", "Ask", "14-bowl", 90]]:
		await stand(main.room.stations.filter(func(s): return s.picks == [what[0]])[0].pos)
		main.interact()
		await wait(4)
		for b in main.ui.sheet_box.get_children():
			if b is Button and b.text.begins_with(what[1]):
				b.pressed.emit()
				break
		for i in 3:
			await wait(what[3] / 3)
			await shot("%s-%d" % [what[2], i])
		main.scenes.skip()
		await wait(4)
		main.ui.close_sheet()
