extends "res://tests/tour.gd"
## The Chromewire: in from the Data Den, every node on foot, the way out, being traced, what it changes in the city, and old saves.
## godot --headless --fixed-fps 30 --path . res://tests/wire.tscn
## Pictures: godot --path . res://tests/wire.tscn -- film out=/tmp/x  (and `walls` for the firewalls only)
const STEP := 0.5
var ok := true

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
		await _film()
		OS.kill(OS.get_process_id())
		return
	await _levels()
	main.st.s.sk.tech = 6.0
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
			return
	check(false, "the screen stays dark")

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
	check(main.st.s.cr == before + main.State.ROOT_PAY, "the Root pays %d" % (main.st.s.cr - before))
	check(room.carrying, "no data")
	await to_station("Jack out with the data")
	main.interact()
	await wait(1)
	await settle()
	check(main.room.kind == "den", "not back in the den")
	check(main.st.s.cr > before + main.State.ROOT_PAY + 100, "the ledger pays nothing")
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
	for id in room.WireMap.NODES:
		if seen.any(func(q): return Vector2(q.x * STEP - room.nodes[id].pos.x, q.y * STEP - room.nodes[id].pos.z).length() < 1.2):
			got.append(id)
	return got

func _levels() -> void:
	check(main.State.BGS.street.s.tech == 1, "the lowest start is another one")
	for e in [[1.0, ["metro"]], [1.99, ["metro"]], [2.0, ["metro", "vault"]], [4.0, ["metro", "vend", "vault"]], [6.0, ["metro", "vend", "vault", "root"]]]:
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
	check(main.room.carrying, "the ledger needs a lock although minigames are off")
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
	main.st.s.sk.tech = 6.0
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
