extends "res://tests/tour.gd"
## The Chromewire: in from the Data Den, every node on foot, the way out, being traced, what it changes in the city, and old saves.
## godot --headless --fixed-fps 30 --path . res://tests/wire.tscn  (-- part=levels, part=chain, part=six, part=stealth or part=run for one of them)
## Pictures: godot --path . res://tests/wire.tscn -- film out=/tmp/x  (and `walls` for the firewalls only, `docks` for the Docks, `six` for the others or `sixSG` for some)
const STEP := 0.5
var ok := true
var part := "" # all of it

func check(yes: bool, what: String) -> void:
	if not yes:
		ok = false
		print("PROBLEM ", what)

func _run() -> void:
	seed(5)
	await wait(2)
	main.new_life()
	main.st.s.cr = 500
	main.st.s.energy = 90.0
	if "film" in OS.get_cmdline_user_args():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("out="):
				out = a.substr(4)
				DirAccess.make_dir_recursive_absolute(out)
		if "docks" in OS.get_cmdline_user_args():
			await _film_docks()
		elif Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("six")):
			await _film_six(Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("six"))[0].substr(3))
		else:
			await _film()
		OS.kill(OS.get_process_id())
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.substr(5)
	if part in ["", "levels"]:
		await _levels()
	if part in ["", "chain"]:
		await _chain()
	if part == "" or part.begins_with("six"): # or part=sixSG for some of them, by their letters
		await _six(part.substr(3))
	if part == "" or part.begins_with("stealth"): # or part=stealthH
		await _stealth(part.substr(7))
	if part in ["", "run"]:
		main.leave_room()
		main.st.s.erase("wire") # the parts before this one own every Root
		main.st.s.erase("seen") # and have been to every district, which makes the metro free
		main.st.s.sk.tech = 4.0
		await _table()
		await _locks()
		await _whole_run()
		await _traced()
		await _plain()
		_old_save()
	print("WIRE OK" if ok else "WIRE FAILED")
	get_tree().quit()

func settle() -> void:
	for i in 200:
		await get_tree().process_frame
		if not main._moving:
			begin()
			return
	check(false, "the screen stays dark")

## Past the instructions, if there are any.
func begin() -> void:
	if not main.ui.waiting.is_empty():
		main.ui.begin_game()

func to_station(label: String) -> void:
	for s in main.room.stations:
		if s.label.begins_with(label):
			main.player.position = s.pos
	await wait(2)
	check(main.near.get("label", "").begins_with(label), "E does not offer '%s' but '%s'" % [label, main.near.get("label", "")])

func press(starts: String) -> void:
	for b in main.ui.sheet_box.get_children():
		if b is Button and b.text.begins_with(starts):
			check(not b.disabled, starts + " cannot be chosen: " + b.text)
			b.pressed.emit()
			return
	check(false, "no entry " + starts)

## Plays the lock as a person would: waits for the gap, then Space.
func pick() -> void:
	begin()
	var g = main.ui.game
	check(g != null, "no lock")
	for i in 3000:
		if g == null or not is_instance_valid(g) or g.over:
			return
		if absf(angle_difference(g.dial.angle, g.dial.gaps[g.dial.at])) < 0.2:
			g.key(KEY_SPACE)
		await get_tree().process_frame
	check(false, "a lock never opens")

func _table() -> void:
	main.enter_room("den")
	await wait(3)
	await to_station("Look into the Chromewire")
	main.interact()
	await wait(2)
	check(main.ui.sheet_open(), "the table has no menu")
	print(main.venues.chromewire().text)
	main.st.s.energy = 10.0
	check(main.venues.chromewire().acts[0].why != "", "one can go in dead tired")
	main.st.s.energy = 90.0
	var menu: Dictionary = main.venues.station("den", [])
	check(menu.acts.size() == 4, "the netruns are gone")

## A press outside the gap costs time, and leaving a lock costs nothing.
func _locks() -> void:
	press("Break into the Chromewire")
	await wait(2)
	check(main.ui.game == null, "the lock turns before anybody has read about it")
	begin()
	var g = main.ui.game
	check(g != null, "no lock on the table")
	g.dial.angle = g.dial.gaps[0] + PI
	g.key(KEY_SPACE)
	check(g.misses == 1 and g.dial.at == 0, "a miss does not count")
	main.ui.close_sheet()
	await wait(2)
	check(main.room.kind == "den" and main.st.s.energy > 85.0, "leaving the lock goes wrong")
	await to_station("Look into the Chromewire")
	main.interact()
	await wait(2)

func _whole_run() -> void:
	var before: int = main.st.s.cr
	press("Break into the Chromewire")
	await wait(1)
	await pick()
	await settle()
	var room = main.room
	check(room.kind == "wire", "the lock does not lead into the Chromewire")
	check(main.room_id == "den" and main.State.load_save().get("in", "") in ["den"], "the save has lost the den")
	_reach(room)
	var energy: float = main.st.s.energy
	check(energy < 85.0, "a run costs no energy")
	check(room.watchers.size() == 3, "watchers: %d" % room.watchers.size())
	# the root is deaf at first
	await to_station("The Root is locked")
	main.interact()
	await wait(1)
	check(main.ui.game == null, "the Root opens too early")
	# time runs outside a menu, stands still in the settings, runs in a lock
	var t: float = room.left
	await wait(30)
	check(room.left < t - 0.5, "the trace does not run")
	main.ui.open_settings()
	await wait(1)
	t = room.left
	await wait(30)
	check(is_equal_approx(room.left, t), "the trace runs in the settings")
	main.ui.close_sheet()
	# a watcher bites once, not every frame
	main.player.position = room.watchers[0].node.position + room.SPOT
	t = room.left
	await wait(6)
	check(room.left < t - 13.0 and room.left > t - 16.0, "a bite costs %.1f" % (t - room.left))
	for w in room.watchers:
		w.wait = 1e6
		w.node.position = Vector3(0, 0, 500)
		w.path = PackedVector3Array([Vector3(0, 0, 500), Vector3(0, 0, 501)])
	room.left = 110.0
	for e in ["Break into: Metro", "Break into: Vending", "Break into: Pawn", "Break into: The Root"]:
		await to_station(e)
		main.interact()
		await wait(1)
		t = room.left
		await wait(15)
		check(room.left < t - 0.3, "the trace waits for the lock")
		await pick()
		await wait(1)
		check(main.ui.game == null and not main.ui.sheet_open(), "the lock stays on the screen")
	print("trace left after four locks: %d s" % room.left)
	check(main.st.cracked(), "the Root is not cracked")
	check(main.st.s.cr == before + main.Interior.WireMap.DISTRICTS.K.pay, "the Root pays %d" % (main.st.s.cr - before))
	check(room.run.loot == ["K"], "no data")
	await to_station("Jack out with the data")
	main.interact()
	await wait(1)
	await settle()
	check(main.room.kind == "den", "not back in the den")
	check(main.st.s.cr > before + main.Interior.WireMap.DISTRICTS.K.pay + 100, "the ledger pays nothing")
	check(main.st.wired("vault"), "the ledger can be sold twice a day")
	check(main.player.find_children("*", "MeshInstance3D", true, false).all(func(m): return m.material_overlay == null), "the player still glows")
	check(not main.room.blocked(main.player.position, 0.55), "back inside the furniture")
	# the city knows
	main.leave_room()
	await wait(2)
	var free: Array = main.venues.vending("food").acts
	check(free.all(func(a): return "0¢" in a.label or not "¢" in a.label), "the machines still want money: " + str(free.map(func(a): return a.label)))
	check(main.venues.fare() == 0, "the metro still costs money")
	main.player.position = Vector3(0, 0, 20)
	check(main.venues.fare() == 6 and main.venues._machine("food").acts[0].label != free[0].label, "it is free everywhere")
	main.st.s.day += 1
	check(main.st.wired("metro") and main.st.wired("vend") and not main.st.wired("vault"), "the next day is wrong")

## Whether every node can be walked to from where one comes in.
func _reach(room) -> void:
	check(not room.blocked(room.SPOT + room.spawn, 0.55), "one comes in inside a wall")
	var seen := _flood(room)
	_nodes_near(room, seen)

func _flood(room) -> Array:
	var start := Vector2i(roundi(room.spawn.x / STEP), roundi(room.spawn.z / STEP))
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	while todo:
		var c: Vector2i = todo.pop_back()
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + o
			if not seen.has(q) and not room.blocked(room.SPOT + Vector3(q.x, 0, q.y) * STEP, 0.55):
				seen[q] = true
				todo.append(q)
	return seen.keys()

func _nodes_near(room, seen: Array) -> void:
	for id in room.nodes:
		var best := INF
		for q in seen:
			best = minf(best, Vector2(q.x * STEP - room.nodes[id].pos.x, q.y * STEP - room.nodes[id].pos.z).length())
		check(best < 1.2, "cannot walk to %s, closest %.1f" % [id, best])
	for w in room.wires:
		var long := 0.0
		for k in w.path.size() - 1:
			long += w.path[k].distance_to(w.path[k + 1])
			for s in 5:
				var p: Vector3 = w.path[k].lerp(w.path[k + 1], s / 4.0)
				if k > 0 and k < w.path.size() - 2:
					check(not room.blocked(room.SPOT + p, 0.5), "the wire %s goes through a wall at %s" % [w.ends, p])
		print("wire %s: %d m" % [w.ends, long])

## Which nodes a life with this much Tech can walk to.
func _within(tech: float) -> Array:
	main.st.s.sk.tech = tech
	main.st.s.energy = 90.0
	main.enter_room("den")
	main.dive(0)
	await settle()
	var room = main.room
	var seen := _flood(room)
	var got := []
	for id in room.map.nodes:
		if seen.any(func(q): return Vector2(q.x * STEP - room.nodes[id].pos.x, q.y * STEP - room.nodes[id].pos.z).length() < 1.2):
			got.append(id)
	return got

func _levels() -> void:
	check(main.State.BGS.street.s.tech == 1, "the lowest start is another one")
	for e in [[1.0, ["metro"]], [1.99, ["metro"]], [2.0, ["metro", "vault"]], [3.0, ["metro", "vend", "vault"]], [4.0, ["metro", "vend", "vault", "root"]]]:
		var got: Array = await _within(e[0])
		check(got == e[1], "Tech %s reaches %s" % [e[0], got])
	# a beginner: a line at the firewall, one node, and a hint about the next step
	await _within(1.0)
	var room = main.room
	for id in room.zones:
		check(room.zones[id].gates.size() > 0, "no gate in the firewall " + id)
		for g in room.zones[id].gates:
			check(not room.blocked(room.SPOT + g, 0.55) or id != "east" and id != "south", "nobody can stand at the gate of " + id)
	check(room.zones.west.signs.map(func(l): return l.visible) == [true, false], "signs of the west side: " + str(room.zones.west.signs.map(func(l): return l.visible)))
	main.player.position = room.SPOT + room.zones.east.gates[0]
	await wait(2)
	check(main.near.get("label", "").begins_with("Firewall: needs Tech 2, you have 1"), "the firewall says '%s'" % main.near.get("label", ""))
	main.interact()
	check(main.ui.toast_label.text.contains("night courses"), "no advice at the firewall")
	room.opened("metro")
	check(main.st.wired("metro") and room.goal().contains("Tech 2"), "a beginner reads: " + room.goal())
	print(main.venues.chromewire().text)
	check(main.venues.chromewire().text.count("needs Tech") == 3, "the table hides the levels")
	# a life from build 25 that has cracked the Root, or opened a node, keeps it with any Tech
	main.st.s["wire"] = {"day": int(main.st.s.day), "open": ["vend"], "root": false}
	check(main.st.wired("vend"), "an open node is lost for want of Tech")
	main.st.s["wire"] = {"day": 1, "open": [], "root": true}
	check((await _within(1.0)).size() == 4 and not main.venues.chromewire().text.contains("needs Tech"), "whoever cracked the Root is shut out")
	check(main.st.wired("metro") and main.st.wired("vend"), "the reward of the Root is gone")
	main.st.s.erase("wire")
	main.leave_room()

func _traced() -> void:
	main.enter_room("den")
	main.st.s.energy = 90.0
	main.dive(2)
	await settle()
	check(main.room.watchers.size() == 5, "no more watchers after the Root")
	check(main.room.left < 101.0, "misses at the table cost nothing")
	await to_station("Break into: Pawn")
	main.interact()
	await wait(2)
	var cr: int = main.st.s.cr
	main.room.left = 0.05
	await wait(5)
	await settle()
	check(main.room.kind == "den" and main.ui.game == null and not main.ui.sheet_open(), "the trace does not throw the player out")
	check(main.st.s.cr == cr - 20, "being traced costs %d" % (cr - main.st.s.cr))
	check(not main.st.wired("vault"), "traced, but the ledger was sold")
	# back to the title from inside, and on again
	main.dive(0)
	await settle()
	main.to_title()
	await wait(3)
	main.continue_life()
	await wait(3)
	check(main.room != null and main.room.kind == "den", "continuing does not lead to the den")

## A life from build 26 that has cracked the Root: the gate is open, and the Docks work from both sides.
func _chain() -> void:
	main.st.s["wire"] = {"day": 1, "open": [], "root": true}
	main.st.s.sk.tech = 4.0
	main.st.s.energy = 90.0
	main.leave_room()
	main.enter_room("courier")
	await wait(3)
	await to_station("Look into the Chromewire")
	main.interact()
	await wait(3)
	check(main.ui.sheet_open() and main.venues.chromewire().acts[0].why != "", "the terminal in the Docks works before anybody was there")
	print(main.venues.chromewire().text)
	main.ui.close_sheet()
	main.enter_room("den")
	main.dive(0)
	await settle()
	_reach(main.room)
	await to_station("Break into: Pawn")
	main.room.opened("vault")
	await to_station("Cross into The Docks")
	var t: float = main.room.left
	main.interact()
	await wait(1)
	await settle()
	var room = main.room
	check(room.district == "Q" and room.left > 100.0, "the gate leads nowhere")
	check(main.st.woken("Q") and main.State.load_save().wire.woke == ["Q"], "the terminal in the Docks sleeps on")
	check(main.player.find_children("*", "MeshInstance3D", true, false).any(func(m): return m.material_overlay != null), "the player lost the glow at the gate")
	check(room.run.loot == ["K"], "the data stayed behind at the gate")
	# at Tech 4 the quay is shut, at 5 it opens
	var cranes: Array = room.twists[0].all
	check(cranes.size() == 4, "no cranes")
	room.twists[0].all = []
	var seen := _flood(room)
	var near := func(id: String) -> bool: return seen.any(func(q): return Vector2(q.x * STEP - room.nodes[id].pos.x, q.y * STEP - room.nodes[id].pos.z).length() < 1.2)
	check(near.call("metro") and near.call("dispatch") and near.call("exit") and not near.call("vault") and not near.call("root"), "Tech 4 opens the wrong part of the Docks")
	main.st.s.sk.tech = 5.0
	room._paint_all()
	_reach(room)
	# cranes: clear of every node and building, solid, and they hurt once and let go
	for c in cranes:
		for n in 21:
			c.node.position = c.a + c.way * c.long * n / 20.0
			for id in room.nodes:
				check(not room.twists[0]._inside(c, room.nodes[id].pos, 2.2), "a crane runs over " + id)
			for x in [-2.8, 0.0, 2.8]:
				check(not room.walled(room.SPOT + c.node.position + c.side * x, 0.3), "a crane goes through a wall at %s" % [c.node.position + room.WireMap.middle("Q")])
	room.twists[0].all = cranes
	for w in room.watchers:
		w.wait = 1e6
		w.node.position = Vector3(0, 0, 500)
		w.path = PackedVector3Array([Vector3(0, 0, 500), Vector3(0, 0, 501)])
	var c: Dictionary = cranes[0]
	c.along = 10.0
	c.dir = 1.0
	c.wait = 0.0
	room.twists[0]._place(c)
	main.player.position = room.SPOT + c.a + c.way * 14.0
	room._safe = 0.0
	check(not main._blocked(main.player.position.x, main.player.position.z), "one is stuck in front of a crane")
	var before: float = room.left
	await wait(45)
	check(room.left < before - 8.0 and room.left > before - 11.0, "a crane costs %.1f" % (before - room.left))
	check(main.ui.toast_label.text.contains("crane"), "nobody says what happened")
	var me: Vector3 = main.player.position
	check(not main._blocked(me.x + 0.3, me.z) or not main._blocked(me.x - 0.3, me.z), "one is stuck inside a crane")
	c.wait = 1e6
	main.player.position = room.SPOT + c.a - c.way * 4.0
	check(room.blocked(room.SPOT + c.node.position, 0.55), "one can walk through a container")
	# back and forth: every district keeps its own clock
	await to_station("Cross into The Slums")
	main.interact()
	await wait(1)
	await settle()
	check(main.room.district == "K" and absf(main.room.left - t) < 3.0, "the trace in the Slums went from %.0f to %.0f" % [t, main.room.left])
	await to_station("Cross into The Docks")
	main.interact()
	await wait(1)
	await settle()
	room = main.room
	check(room.left < before - 8.0, "the gate gives a fresh trace every time")
	for id in ["metro", "dispatch", "vault"]:
		check(not room.shut_out(id), id + " is shut")
		check(room.shut_out("root"), "the Root of the Docks opens too early")
		room.opened(id)
	check(not room.shut_out("root"), "the Root of the Docks stays deaf")
	var cr: int = main.st.s.cr
	room.opened("root")
	check(main.st.cracked("Q") and main.st.s.cr == cr + 600, "the Root of the Docks pays %d" % (main.st.s.cr - cr))
	var dear: int = main.venues.run_pay(0, 100.0)
	var open: Dictionary = main.st.s.wire
	main.st.s.erase("wire")
	var plain: int = main.venues.run_pay(0, 100.0)
	main.st.s["wire"] = open
	check(dear == int(round(plain * 1.25)), "dispatch pays %d instead of %d" % [dear, plain])
	await to_station("Jack out with the data")
	cr = main.st.s.cr
	main.interact()
	await wait(1)
	await settle()
	check(main.room.kind == "den", "the body is not where it was")
	check(main.st.wired("vault", "K") and main.st.wired("vault", "Q") and main.st.s.cr > cr + 300, "two sets of data pay %d" % (main.st.s.cr - cr))
	# the next day, straight in from the Docks
	main.st.s.day += 1
	check(main.st.wired("dispatch", "Q") and main.st.wired("metro", "Q") and not main.st.wired("vault", "Q"), "the Docks forget the Root")
	main.save()
	main.st.s = main.State.load_save()
	check(main.st.cracked("K") and main.st.cracked("Q") and main.st.woken("Q"), "the chain is not in the save")
	main.enter_room("courier")
	main.st.s.energy = 90.0
	await to_station("Look into the Chromewire")
	main.interact()
	await wait(3)
	print(main.venues.chromewire().text)
	press("Break into the Chromewire")
	await wait(1)
	await pick()
	await settle()
	check(main.room.kind == "wire" and main.room.district == "Q" and main.room_id == "courier", "the terminal in the Docks leads elsewhere")
	check(main.room.watchers.size() == 4, "watchers in the Docks: %d" % main.room.watchers.size())
	await to_station("Jack out")
	main.interact()
	await wait(1)
	await settle()
	check(main.room.kind == "courier" and not main.room.blocked(main.player.position, 0.55), "back in the wrong place")
	# the metro of the Docks, and only there
	main.leave_room()
	main.st.s.wire.erase("root")
	main.player.position = Vector3(51, 0, 134)
	check(main.venues.fare() == 0, "the metro in the Docks costs money")
	main.player.position = Vector3(-107, 0, 136)
	check(main.venues.fare() == 6, "the Docks pay for the metro in the Slums")
	check(main.venues.goals().text.contains("Crack every Root"), "the goals do not know the chain")
	main.st.s.erase("wire")

## The table in its room, for a district that is not one of City.PLACES by the door of its business.
func _terminal(d: String) -> String:
	var kind: String = main.Interior.WireMap.DISTRICTS[d].room
	return kind if main.City.PLACES.has(kind) else main.Interior.Business.LIST[kind].door

func _near(room, seen: Array, at: Vector3, r := 1.2) -> bool:
	return seen.any(func(q): return Vector2(q.x * STEP - at.x, q.y * STEP - at.z).length() < r)

func _twist(room, what: String):
	for t in room.twists:
		if t.what == what:
			return t
	return null

## The districts after the Docks: every one from its table to the gate of the next.
func _six(only := "") -> void:
	var W = main.Interior.WireMap
	main.leave_room()
	main.st.s.erase("wire")
	for k in range(2, W.CHAIN.size()):
		var d: String = W.CHAIN[k]
		if only and not d in only:
			continue
		print("---- ", W.title(d))
		main.st.s["wire"] = {"day": 1, "open": [], "root": true, "in": {}, "woke": []}
		for o in W.CHAIN.slice(1, k):
			main.st.s.wire["in"][o] = {"day": 1, "open": [], "root": true}
		var map: Dictionary = W.DISTRICTS[d]
		var level: int = W.need(d, "root")
		main.st.s.sk.tech = level - 1.0
		main.st.s.energy = 90.0
		main.enter_room(_terminal(d))
		await wait(3)
		check(W.home(main.room.kind) == d and not main.room.awake, "the terminal of %s is awake too early" % d)
		for s in main.room.stations: # everything in the room can still be walked to
			check(_near(main.room, _flood(main.room), s.pos - main.room.SPOT, 1.0), "%s: cannot get to '%s'" % [main.room.kind, s.label])
		main.st.wake(d)
		main.enter_room(_terminal(d))
		await to_station("Look into the Chromewire")
		main.interact()
		await wait(3)
		check(main.ui.sheet_open() and main.venues.chromewire().acts[0].why == "", "the terminal of %s does not work" % d)
		print(main.venues.chromewire().text)
		main.ui.close_sheet()
		main.dive(0)
		await settle()
		var room = main.room
		check(room.district == d and room.twists.size() == map.twists.size(), "wrong district")
		var on: Array = room.twists
		room.twists = []
		var seen := _flood(room)
		for id in room.nodes:
			if id.begins_with("~"):
				continue
			var shut: bool = level > 0 and id in ["vault", "root"] and main.st.gets_past(level, d) == false
			var inside: bool = room.zones.values().any(func(z): return z.rect.has_point(Vector2(room.nodes[id].pos.x, room.nodes[id].pos.z)))
			check(not shut or inside, "%s: %s is not behind the firewall" % [d, id])
			check(_near(room, seen, room.nodes[id].pos) != inside, "%s, Tech %d: %s %s" % [d, level - 1, id, "can be reached" if inside else "cannot be reached"])
		main.st.s.sk.tech = float(level)
		room._paint_all()
		_reach(room)
		seen = _flood(room)
		_clear_twists(room, on, seen)
		room.twists = on
		_length(room)
		# watchers and time do not disturb what follows
		for w in room.watchers:
			w.wait = 1e6
			w.node.position = Vector3(0, 0, 500)
			w.path = PackedVector3Array([Vector3(0, 0, 500), Vector3(0, 0, 501)])
		room._paint_all()
		await _try_twists(room)
		main.player.position = room.SPOT + room.spawn
		room.twists = []
		for id in map.nodes:
			check(not room.shut_out(id), "%s: %s is shut" % [d, id])
			if id != "root":
				check(room.shut_out("root"), "the Root opens too early in " + d)
			room.opened(id)
		check(main.st.cracked(d), "the Root of %s is not cracked" % d)
		room.twists = on
		room._paint_all()
		var next: String = W.after(d)
		if next:
			await to_station("Cross into " + W.title(next))
			main.interact()
			await wait(1)
			await settle()
			check(main.room.district == next and main.st.woken(next), "the gate of %s leads nowhere" % d)
			check(not main.room.blocked(main.player.position, 0.55), "one comes out of the gate in a wall in " + next)
			await to_station("Cross into " + W.title(d))
		else:
			check(W.CHAIN.all(main.st.cracked) and main.venues.goals().text.contains("8/8"), "the chain has no end")
			await to_station("Jack out with the data")
			main.interact()
			await wait(1)
			await settle()
			check(main.room.kind == map.room and not main.room.blocked(main.player.position, 0.55), "back in the wrong place")
	_rewards()

## Nothing dangerous on the doorstep of a node, everything on open ground.
func _clear_twists(room, on: Array, seen: Array) -> void:
	var real: Array = room.nodes.keys().filter(func(id): return not id.begins_with("~"))
	room.twists = on
	for id in real:
		var p: Vector3 = room.nodes[id].pos
		var f = _twist(room, "flares")
		if f:
			for a in f.all:
				check(maxf(absf((p - a.at).dot(a.side)) - a.wide * 0.5, absf((p - a.at).dot(a.way)) - f.FIELD * 0.5) > 1.6, "a flare reaches " + id)
		var h = _twist(room, "hedges")
		if h:
			for a in h.all:
				check(not h._near(a, p, 2.0), "a hedge grows over " + id)
		var c = _twist(room, "cameras")
		if c:
			for a in c.all:
				check(a.pos.distance_to(p) > 5.0, "a camera stands on " + id)
		var cr = _twist(room, "cranes")
		if cr:
			for a in cr.all:
				for n in 21:
					a.node.position = a.a + a.way * a.long * n / 20.0
					check(not cr._inside(a, p, 2.0), "a crane runs over " + id)
					check(not room.walled(room.SPOT + a.node.position, 0.3), "a crane goes through a wall")
	var f = _twist(room, "flares")
	if f:
		for a in f.all:
			check(not room.walled(room.SPOT + a.at, 0.3), "a flare in a wall at %s" % [a.at + room.WireMap.middle(room.district)])
	var h = _twist(room, "hedges")
	if h:
		for a in h.all:
			for e in [a.a, a.b]:
				check(room.walled(room.SPOT + e, 1.5), "a hedge ends in the open at %s" % [e + room.WireMap.middle(room.district)])
			check(not room.walled(room.SPOT + (a.a + a.b) * 0.5, 0.3), "a hedge in a wall at %s" % [a.a + room.WireMap.middle(room.district)])
	var de = _twist(room, "decoys")
	if de:
		for id in de.all:
			var p: Vector3 = de.all[id].pos
			check(_near(room, seen, p), "cannot walk to decoy %s" % [p + room.WireMap.middle(room.district)])
			for w in room.wires:
				for n in w.path.size() - 1:
					var q: Vector3 = Geometry3D.get_closest_point_to_segment(p, w.path[n], w.path[n + 1])
					check(q.distance_to(p) > 2.5, "a decoy hangs on the wire %s at %s" % [w.ends, p + room.WireMap.middle(room.district)])
			for o in real:
				check(room.nodes[o].pos.distance_to(p) > 8.0, "a decoy stands beside " + o)
	var n = _twist(room, "night")
	if n:
		for l in n.all:
			check(_near(room, seen, l.pos, 2.0), "cannot walk to the lantern at %s" % [l.pos + room.WireMap.middle(room.district)])
	var c = _twist(room, "cameras")
	if c:
		for a in c.all:
			check(not room.walled(room.SPOT + a.pos, 0.2), "a camera in a wall at %s" % [a.pos + room.WireMap.middle(room.district)])
			check(a.free[posmod(roundi(a.mid / TAU * c.CUTS), c.CUTS)] > 8.0, "a camera looks at a wall at %s" % [a.pos + room.WireMap.middle(room.district)])
	room.twists = []

## How far it is to all nodes and out again, by the shortest order.
func _length(room) -> void:
	var grid = room.WireMap.grid(room.solids, room.district, 0.9)
	var far := func(a: String, b: String) -> float:
		var way: PackedVector3Array = room.WireMap.path(grid, room.nodes[a].pos, room.nodes[b].pos)
		var sum := 0.0
		for k in way.size() - 1:
			sum += way[k].distance_to(way[k + 1])
		return sum
	var best := INF
	var ids: Array = room.map.nodes.keys().filter(func(id): return id != "root")
	for a in ids:
		for b in ids:
			for c in ids:
				if a != b and b != c and a != c:
					best = minf(best, far.call("exit", a) + far.call(a, b) + far.call(b, c) + far.call(c, "root") + far.call("root", "exit"))
	print("%s: all nodes and back %d m, %d s walking, %d s sprinting" % [room.district, best, best / 8.5, best / 15.0])
	check(best < 750.0, "too far for one trace")

func _try_twists(room) -> void:
	var f = _twist(room, "flares")
	if f:
		var a: Dictionary = f.all[0]
		main.player.position = room.SPOT + a.at
		room._safe = 0.0
		var t: float = room.left
		var warned := false
		for i in 120:
			var h: float = f._heat(a)
			await wait(1)
			warned = warned or h > 0.0 and h < 1.0
			if room.left < t - 7.0:
				break
			check(h < 2.0 or i < 2, "a flare burns nobody")
		check(warned and room.left < t - 8.0, "a flare does not glow before it burns, or does not hurt")
		# a sprint through the whole lane is possible without a burn: some start works, and one can stand between two fields
		if f.all.size() > 1 and f.all[1].way == a.way:
			check(not f._over(a, (a.at + f.all[1].at) * 0.5) and not f._over(f.all[1], (a.at + f.all[1].at) * 0.5), "no room between two flares")
	var de = _twist(room, "decoys")
	if de:
		var id: String = de.all.keys()[0]
		check(room.nodes[id].label.text == room.nodes[de.all[id].of].label.text, "a decoy gives itself away")
		main.player.position = room.SPOT + de.all[id].pos
		var t: float = room.left
		await wait(2)
		check(main.near.get("label", "").begins_with("Break into"), "E does not see the decoy but '%s'" % main.near.get("label", ""))
		main.interact()
		await wait(2)
		check(room.left < t - 8.0 and not room.nodes[id].gem.visible and main.ui.game == null, "a decoy does nothing")
	var h = _twist(room, "hedges")
	if h:
		await _hedges(room, h)
	var n = _twist(room, "night")
	if n:
		var l: Dictionary = n.all[-1]
		main.player.position = room.SPOT + l.pos + Vector3(8, 0, 0)
		await wait(60)
		var dim: float = room.env.fog_density
		main.player.position = room.SPOT + l.pos + Vector3(2.5, 0, 0)
		await wait(60)
		check(l.lit and dim > 0.06 and room.env.fog_density < 0.02, "a lantern does not light up: %.3f, then %.3f" % [dim, room.env.fog_density])
		if room.district == "L":
			main.player.position = room.SPOT + room.nodes.exit.pos
			await wait(3)
			check(not room.nodes.vault.label.visible and not n.sees(room.nodes.vault.pos), "one sees everything in the dark")
	var c = _twist(room, "cameras")
	if c:
		var a: Dictionary = c.all[0]
		var w: Dictionary = room.watchers[0]
		w.node.position = room.nodes.metro.pos + Vector3(0, 0, 0)
		room._safe = 0.0
		var hit := false
		for i in 400:
			main.player.position = room.SPOT + a.pos + Vector3(sin(a.mid), 0, cos(a.mid)) * 6.0
			if w.node.position.distance_to(main.player.position - room.SPOT) < 6.0:
				break
			await wait(1)
			if a.seen > 0.0:
				hit = true
		check(hit, "a camera never sees anybody")
		check(w.node.position.distance_to(room.nodes.metro.pos) > 5.0 or w.node.position.distance_to(a.pos) < 20.0, "no watcher comes when a camera calls")
	var hu = _twist(room, "hunters")
	if hu:
		await _watched(room, hu)

## A watcher sees what is in its light and nothing else, takes its time, and can be shaken off.
func _watched(room, hu) -> void:
	var rest: Array = room.twists
	room.twists = [hu]
	var w: Dictionary = room.watchers[0]
	w.path = room.wires[1].path
	w.long = 1.0
	w.along = 0.0
	w.wait = 1e6
	w.node.position = room._point(w.path, 0.0)
	var to: Vector3 = Vector3(sin(room.facing), 0, cos(room.facing)) if w.path[0].distance_to(room.nodes.exit.pos) < 1.0 else (w.path[1] - w.path[0]).normalized()
	var calm := func() -> void:
		w.merge({"face": atan2(to.x, to.z), "last": w.node.position, "doubt": 0.0, "hunt": 0.0, "calm": 0.0, "away": false}, true)
		room._safe = 0.0
	var before: Vector3 = room.SPOT + w.node.position + to * 9.0
	var behind: Vector3 = room.SPOT + w.node.position - to * 4.0
	calm.call()
	main.player.position = behind
	var t: float = room.left
	await wait(90)
	check(w.doubt == 0.0 and w.hunt <= 0.0, "a watcher sees behind itself")
	main.player.position = before
	await wait(24)
	check(w.doubt > 0.5 and w.hunt <= 0.0 and w.sign.text == "?", "no warning before the chase")
	main.player.position = behind
	await wait(60)
	check(w.hunt <= 0.0 and w.doubt == 0.0, "stepping out of the light does not help")
	main.player.position = before
	await wait(48)
	check(w.hunt > 0.0 and w.sign.text == "!", "a watcher never makes up its mind")
	await wait(70)
	check(room.left < t - 14.0 - 4.0, "a chase does not end with a bite, trace %.1f to %.1f" % [t, room.left])
	# somebody who is gone when it gets there is left alone
	w.node.position = room._point(w.path, 0.0)
	calm.call()
	main.player.position = before
	await wait(48)
	check(w.hunt > 0.0, "no second chase")
	main.player.position = room.SPOT + Vector3(0, 0, 300)
	await wait(100)
	check(w.hunt <= 0.0, "a watcher does not give up")
	var post: Vector3 = room._point(w.path, w.along)
	await wait(200)
	check(w.node.position.distance_to(post) < 1.0, "a watcher does not go home, still %.1f m away" % w.node.position.distance_to(post))
	w.node.position = Vector3(0, 0, 500)
	w.path = PackedVector3Array([Vector3(0, 0, 500), Vector3(0, 0, 501)])
	room.twists = rest

## Walks to and fro through the hedges for a long time: they close, and never lock the player in.
func _hedges(room, h) -> void:
	var a: Dictionary = h.all[0]
	var mid: Vector3 = (a.a + a.b) * 0.5
	main.player.position = room.SPOT + mid - a.out * 2.0
	await wait(2)
	main.player.position = room.SPOT + mid + a.out * 3.5
	await wait(2)
	check(a.shut and room.blocked(room.SPOT + mid, 0.55), "a hedge does not grow")
	check(not main._blocked(main.player.position.x, main.player.position.z), "one is stuck in a hedge")
	var rest: Array = room.twists
	var grid = room.WireMap.grid(room.solids, room.district, 0.9)
	var most := 0
	for i in 60:
		# from where the player is, only to where they can walk: along the way, step by step
		h._mark()
		var goal: Vector3 = h.all[randi() % h.all.size()].a.lerp(h.all[randi() % h.all.size()].b, randf()) if i % 2 else room.nodes.values().pick_random().pos
		var way: PackedVector3Array = room.WireMap.path(h._grid, main.player.position - room.SPOT, goal)
		for k in way.size() - 1:
			for n in ceili(way[k].distance_to(way[k + 1])):
				var p: Vector3 = way[k].move_toward(way[k + 1], n)
				if room.blocked(room.SPOT + p, 0.55):
					continue
				main.player.position = room.SPOT + p
				h.update(0.033, main.player, false)
		most = maxi(most, h.all.filter(func(x): return x.shut).size())
		if i % 6 == 0:
			room.twists = [h]
			var start: Vector3 = main.player.position - room.SPOT
			var was: Vector3 = room.spawn
			room.spawn = start
			var seen := _flood(room)
			room.spawn = was
			room.twists = rest
			for id in room.nodes:
				if not id.begins_with("~"):
					check(_near(room, seen, room.nodes[id].pos), "%s: locked in, no way to %s after %d walks" % [room.district, id, i])
	print("hedges: up to %d of %d closed" % [most, h.all.size()])
	check(most > 1, "hedges hardly ever close")

func _rewards() -> void:
	var was: Dictionary = main.st.s.wire
	var all := func() -> Array:
		return [main.venues.gym_fee(15), main.venues.shift_pay(), main.venues._noodle().acts[0].label, main.venues._club().acts[1].label, main.venues._ripper().acts[0].label]
	main.st.s.erase("wire")
	main.st.s.ware = {}
	var before: Array = all.call()
	main.st.s["wire"] = {"day": 1, "open": [], "root": true, "in": {}}
	for d in main.Interior.WireMap.CHAIN.slice(1):
		main.st.s.wire["in"][d] = {"day": 1, "open": [], "root": true}
	print(before, all.call())
	for k in before.size():
		check(str(before[k]) != str(all.call()[k]), "no reward: %s" % before[k])
	check(all.call()[0] == 0 and not "¢" in all.call()[2] and not "¢" in all.call()[3], "it still costs something")
	main.st.s["wire"] = was

## Whether somebody who only walks can get from node to node without being in anybody's sight, and how long that takes; the watchers and
## cameras start somewhere else every time.
func _stealth(only := "") -> void:
	const TICK := 0.25 # 2 metres in it are 8 m/s, a little less than walking
	var W = main.Interior.WireMap
	for d in ["H", "C"]:
		if only and not d in only:
			continue
		for cracked in [false, true]: # the second time there are more of them
			var times := {}
			var sum := []
			for start in 6:
				seed(start)
				main.st.s["wire"] = {"day": 1, "open": [], "root": true, "in": {}, "woke": W.CHAIN.slice(1)}
				for o in W.CHAIN.slice(1):
					main.st.s.wire["in"][o] = {"day": 1, "open": [], "root": o != d or cracked}
				main.st.s.sk.tech = 10.0
				for n in ["energy", "food", "clean", "fun", "social"]:
					main.st.s[n] = 90.0
				main.enter_room(_terminal(d))
				main.dive(0)
				await settle()
				var room = main.room
				var hu = _twist(room, "hunters")
				var ca = _twist(room, "cameras")
				var grid = W.grid(room.solids, d, 0.7)
				main.set_process(false)
				main.player.position = room.SPOT + Vector3(0, 0, 900)
				var plan := [] # what everybody looks at, tick by tick
				for t in 700:
					for k in 6:
						room._t += TICK / 6.0
						for w in room.watchers:
							room._patrol(w, TICK / 6.0)
						ca.update(TICK / 6.0, main.player, false)
					plan.append([room.watchers.map(func(w): return {"node": {"position": w.node.position}, "face": w.face}), ca.all.map(func(c): return {"pos": c.pos, "turn": c.turn, "free": c.free})])
				var seen := func(p: Vector3, t: int) -> bool:
					for w in plan[t][0]:
						if w.node.position.distance_to(p) < 3.0:
							return true
						if hu.spots(w, p):
							return true
					return plan[t][1].any(func(c): return ca.spots(c, p))
				var ids: Array = ["exit"] + room.map.nodes.keys().filter(func(id): return id != "root") + ["root", "exit"]
				var now := 0
				for k in ids.size() - 1:
					var from: Vector2i = W._open(grid, room.nodes[ids[k]].pos)
					var to: Vector2i = W._open(grid, room.nodes[ids[k + 1]].pos)
					var at := {from: 0} # where they can be, and for how many ticks somebody has had an eye on them
					var t := now
					while not at.has(to) and at and t < 690:
						t += 1
						var then := {}
						for q in at:
							for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
								var n: Vector2i = q + o
								if then.get(n, 9) <= maxi(at[q] - 1, 0) or not grid.is_in_boundsv(n) or grid.is_point_solid(n):
									continue
								var eyes: int = at[q] + 1 if seen.call(Vector3(n.x, 0, n.y) * W.CELL, t) else maxi(at[q] - 1, 0)
								if eyes <= 2: # half a second, well before anybody is sure
									then[n] = mini(eyes, then.get(n, 9))
						at = then
					var leg := "%s-%s" % [ids[k], ids[k + 1]]
					times.get_or_add(leg, []).append(roundi((t - now) * TICK) if at.has(to) else -1)
					now = t + int(5.0 / TICK) if at.has(to) else now # the lock takes a while
				sum.append(roundi(now * TICK))
				main.set_process(true)
			print("%s%s: %s, with locks %s s" % [d, " cracked" if cracked else "", times, sum])
			for leg in times:
				check(times[leg].count(-1) <= 0, "%s: no way unseen %s %s" % [d, leg, times[leg]])
			check(sum.max() < 105, "%s: unseen takes longer than the trace: %s" % [d, sum])

## With minigames off.
func _plain() -> void:
	main.st.s.mini = false
	main.st.s.energy = 90.0
	main.ui.open_sheet(main.venues.chromewire)
	press("Break into the Chromewire")
	await settle()
	check(main.room.kind == "wire" and main.room.watchers.is_empty(), "watchers although minigames are off")
	await to_station("Break into: Pawn")
	main.interact()
	await wait(2)
	check(main.room.run.loot == ["K"], "the ledger needs a lock although minigames are off")
	await to_station("Jack out")
	main.interact()
	await wait(1)
	await settle()
	check(main.st.wired("vault"), "no data without minigames")

func _old_save() -> void:
	main.st.s.erase("wire")
	check(not main.st.cracked() and not main.st.wired("metro"), "an older save knows the Chromewire")
	check(main.venues.chromewire().text.contains("listens once"), "wrong text for an older save")

func _film() -> void:
	main.st.s.min = 22 * 60.0
	main.set_quality(2)
	main.ui.toast_panel.visible = false
	main.enter_room("den")
	if not "walls" in OS.get_cmdline_user_args():
		await _film_table()
	main.dive(0)
	await settle()
	var room = main.room
	room._t = 1.1
	await wait(3)
	await shot("3-rising")
	room._t = 5.0
	main.pitch = 0.25
	await wait(8)
	await shot("4-inside")
	for z in ["east", "south"]: # the firewalls, for a life with Tech 1
		var g: Vector3 = room.zones[z].gates[0]
		var way := Vector3(1, 0, 0) if z == "east" else Vector3(0, 0, 1)
		main.player.position = room.SPOT + g - way * (5.0 if z == "east" else 0.0) # the station stands in the way there
		main._focus = main.player.position
		main.player.rotation.y = atan2(way.x, way.z)
		main.yaw = main.player.rotation.y + PI - 0.35
		main.pitch = 0.2
		await wait(8)
		await shot("firewall-" + z)
	main.player.position = room.SPOT + room.zones.east.gates[0]
	await wait(6)
	await shot("firewall-prompt")
	main.set_process(false)
	main.cam.position = room.SPOT + Vector3(20, 75, 85)
	main.cam.look_at(room.SPOT + Vector3(0, 0, 8))
	await wait(6)
	await shot("firewalls-above")
	main.set_process(true)
	if "walls" in OS.get_cmdline_user_args(): # only these
		return
	main.st.s.sk.tech = 4.0
	room._paint_all()
	# a watcher on its wire, from behind the player
	var w: Dictionary = room.watchers[1]
	w.along = w.long * 0.5
	w.wait = 1e6
	var to: Vector3 = room._point(w.path, w.long * 0.5 + 9.0)
	await wait(1)
	var at: Vector3 = w.node.position
	main.player.position = room.SPOT + to
	main._focus = main.player.position
	main.player.rotation.y = atan2(at.x - to.x, at.z - to.z)
	main.yaw = main.player.rotation.y + PI - 0.5
	main.pitch = 0.22
	await wait(8)
	await shot("5-watcher")
	for id in ["metro", "vend", "vault"]:
		main.st.open_wire(id)
	room._paint_all()
	var root: Vector3 = room.nodes.root.pos
	main.player.position = room.SPOT + root + Vector3(3, 0, 11)
	main._focus = main.player.position
	main.player.rotation.y = PI
	main.yaw = -0.2
	main.pitch = 0.16
	main.ui.toast_panel.visible = false
	await wait(8)
	await shot("6-root")
	main.set_process(false)
	main.cam.position = room.SPOT + Vector3(20, 75, 85)
	main.cam.look_at(room.SPOT + Vector3(0, 0, 8))
	await wait(6)
	await shot("7-above")
	print("draws %d tris %dk" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])

func _film_table() -> void:
	main.player.position += Vector3(-1.6, 0, 1.4)
	main.player.rotation.y = 2.3
	main.yaw = 2.3 + PI
	main.pitch = 0.3
	main.ui.toast_panel.visible = false
	await wait(14)
	await shot("1-table")
	main.ui.open_sheet(main.venues.chromewire)
	press("Break into the Chromewire")
	main.ui.game.stop()
	await wait(4)
	await shot("2-lock")
	main.ui.close_sheet()

func _look(at: Vector3, turn: float, tilt: float) -> void:
	main.player.position = main.room.SPOT + at
	main._focus = main.player.position
	main.player.rotation.y = turn
	main.yaw = turn + PI
	main.pitch = tilt
	main.ui.toast_panel.visible = false

## One picture of the way in and one from above for each district after the Docks, and one or two of its twist.
func _film_six(only: String) -> void:
	var W = main.Interior.WireMap
	main.st.s.min = 22 * 60.0
	main.set_quality(2)
	main.st.s["wire"] = {"day": 1, "open": [], "root": true, "in": {"Q": {"day": 1, "open": [], "root": true}}, "woke": W.CHAIN.slice(1)}
	for d in W.CHAIN.slice(2):
		if only and not d in only:
			continue
		main.st.s.sk.tech = W.need(d, "root") - 1.0
		main.enter_room(_terminal(d))
		for s in main.room.stations:
			if s.picks == main.venues.WIRE_PICK:
				_look(s.pos - main.room.SPOT - Vector3(sin(s.face + 0.7), 0, cos(s.face + 0.7)) * 1.2, s.face + 0.5, 0.35)
		await wait(10)
		await shot("%s-1-table" % d)
		main.dive(0)
		await settle()
		var room = main.room
		room._t = 5.0
		main.ui.toast_panel.visible = false
		await wait(5)
		await shot("%s-2-in" % d)
		for t in room.twists:
			await _portrait(room, t, d)
		main.set_process(false)
		for id in room.nodes:
			room.nodes[id].label.visible = true
		room.env.fog_density = 0.011
		room.env.fog_light_color = Color("021a22")
		var far := maxf(room.size.x, room.size.z)
		main.cam.position = room.SPOT + Vector3(0, far * 0.62, room.size.z * 0.5 + far * 0.3)
		main.cam.look_at(room.SPOT + Vector3(0, 0, far * 0.04))
		await wait(4)
		await shot("%s-9-above" % d)
		main.set_process(true)

func _portrait(room, t, d: String) -> void:
	match t.what:
		"flares":
			var a: Dictionary = t.all[0]
			_look(a.at - a.way * 12.0, atan2(a.way.x, a.way.z), 0.25)
			for i in 90:
				await wait(1)
				if t._heat(a) == 2.0:
					break
		"hedges":
			var a: Dictionary = t.all[0]
			var mid: Vector3 = (a.a + a.b) * 0.5
			_look(mid - a.out * 2.0, 0.0, 0.2)
			await wait(2)
			_look(mid + a.out * 3.5, 0.0, 0.2)
			await wait(2)
			_look(mid + a.out * 6.0, atan2(-a.out.x, -a.out.z) + 0.3, 0.25)
			await wait(22)
		"decoys":
			var p: Vector3 = t.all[t.all.keys()[2]].pos
			_look(p + Vector3(3, 0, 9), PI + 0.25, 0.2)
			await wait(6)
		"night":
			var l: Dictionary = t.all[1]
			_look(l.pos + Vector3(1.5, 0, 9), PI, 0.2)
			await wait(40)
			await shot("%s-night-dark" % d)
			_look(l.pos + Vector3(1.5, 0, 2.0), PI, 0.2)
			await wait(2)
			_look(l.pos + Vector3(1.5, 0, 9), PI, 0.2)
			await wait(40)
		"cameras":
			var a: Dictionary = t.all[0]
			_look(a.pos + Vector3(sin(a.mid), 0, cos(a.mid)) * 17.0, a.mid + PI, 0.3)
			await wait(6)
		"hunters":
			var w: Dictionary = room.watchers[0]
			var way := Vector3(-1, 0, 0) # along the south avenue of Helix Heights, or the west of the Plaza
			var start: Vector3 = t.at(Vector2(-14, -101.5) if d == "H" else Vector2(-24, 18))
			w.wait = 1e6
			w.path = PackedVector3Array([start, start + way])
			w.along = 0.0
			w.node.position = w.path[0]
			w.last = w.path[0]
			w.face = atan2(way.x, way.z)
			var aside: Vector3 = way.cross(Vector3.UP)
			_look(w.node.position + way * 16.0 + aside * 1.0, atan2(-way.x, -way.z), 0.3)
			await wait(4)
			await shot("%s-hunters-calm" % d)
			_look(w.node.position + way * 10.0 + aside, atan2(-way.x, -way.z), 0.3)
			for i in 40:
				await wait(1)
				if w.doubt > 0.7:
					break
		_:
			return
	main.ui.toast_panel.visible = false
	await wait(1)
	await shot("%s-%s" % [d, t.what])

func _film_docks() -> void:
	main.st.s.min = 22 * 60.0
	main.set_quality(2)
	main.ui.toast_panel.visible = false
	main.st.s["wire"] = {"day": 1, "open": [], "root": true, "woke": ["Q"]}
	main.st.s.sk.tech = 4.0
	main.enter_room("courier")
	main.player.position += Vector3(1.6, 0, 1.2)
	main.player.rotation.y = 1.9
	main.yaw = 1.9 + PI
	await wait(14)
	await shot("docks-1-table")
	main.enter_room("den")
	main.dive(0)
	await settle()
	main.room._t = 5.0
	_look(main.room.nodes["gate:Q"].pos + Vector3(-1.5, 0, -11), 0.12, 0.2)
	await wait(8)
	await shot("docks-2-gate")
	main.cross("K", "Q", main.room.run)
	await settle()
	var room = main.room
	room._t = 5.0
	await wait(6)
	await shot("docks-3-arrival")
	var c: Dictionary = room.twists[0].all[1]
	c.along = 14.0
	c.wait = 1e6
	room.twists[0]._place(c)
	_look(c.a + c.way * 27.0 + c.side * 1.2, atan2(-c.way.x, -c.way.z) + 0.3, 0.2)
	await wait(8)
	await shot("docks-4-crane")
	main.set_process(false)
	main.cam.position = room.SPOT + Vector3(-10, 75, 85)
	main.cam.look_at(room.SPOT + Vector3(0, 0, 8))
	await wait(6)
	await shot("docks-5-above")
