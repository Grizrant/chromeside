extends "res://tests/tour.gd"
## The one-armed bandits of Lucky Sevens and the four tables of The Loaded Die, played where they stand. What lies on a table or stops
## in a window must be what the game counts and pays, and nothing may be left over when somebody walks away in the middle.
## godot --headless --fixed-fps 20 --path . res://tests/tables.tscn
const DEN := "-4_1_1"
const CASINO := "-4_0_3"
const Dice := preload("res://scripts/tables.gd").Dice
const NAMES := preload("res://scripts/tables.gd").Strip.NAMES
var bad := 0
var ends := {}

func _run() -> void:
	seed(8)
	await wait(2)
	main.new_life()
	main.ui.toast_panel.visible = false
	for look in main.State.LOOKS:
		main.set_look(look)
		main.enter_room(DEN)
		await wait(5)
		for key in ["cards", "liar", "cups", "rats"]:
			for n in 5:
				await _play(key, n)
		for key in ["cards", "liar", "cups", "rats"]:
			for how in ["close", "leave", "title"]:
				for frames in [1, 8, 20, 34, 47, 61, 90, 130]:
					await _walk_away(key, how, frames)
		main.leave_room()
		await wait(3)
		await _bandits()
	print("  how the games ended: ", ends)
	print("TABLES OK" if bad == 0 else "TABLES FAILED: %d" % bad)
	get_tree().quit(mini(bad, 1))

func _fail(why: String) -> void:
	bad += 1
	print("PROBLEM ", why)

func _sit(key: String) -> void:
	main.st.s.cr = 3000
	main.st.s.min = 22 * 60.0
	main.st.s.erase("den")
	for k in main.State.NEEDS:
		main.st.s[k] = 80.0
	for s in main.room.stations:
		if s.get("stage", {}).get("table", "") == key:
			main.player.global_position = s.pos
			main._focus = s.pos
	await wait(4)
	main.interact()
	await wait(20)
	if main.ui.game or not main.ui.sheet_open():
		_fail("%s: the table does not open" % key)

func _press(what: String) -> bool:
	for b in main.ui.sheet_box.find_children("*", "Button", true, false):
		if what in b.text and not b.disabled:
			b.pressed.emit()
			return true
	return false

## What the player does next. Returns whether anything was to be decided.
func _decide(key: String, g, n: int) -> void:
	match key:
		"cards":
			if g.turn == "you":
				if n == 1 and g.felt.hands[1].size() == 2:
					g.double()
				elif g.worth(g.felt.hands[1]) < 14 + n:
					g.hit()
				else:
					g.stand()
		"liar":
			if g.turn == "you":
				if g.by == "them" and (g.bid[0] > 3 or n == 0):
					g.challenge("you")
				else:
					g.want = [mini(g.bid[0] + 1, 10), maxi(g.bid[1], 1)]
					g.raise()
		"cups":
			if g.phase == "pick":
				g.choose(roundi(g.crate.at[g.crate.ball if n != 1 else (g.crate.ball + 1) % 3]))
			elif g.phase == "choose":
				if g.round_ < n:
					g.again()
				else:
					g.cash()
		"rats":
			g.choose(range(5).filter(func(i): return g.track.runners[i].form == n % 5)[0])

func _play(key: String, n: int) -> void:
	await _sit(key)
	if not _press("50¢"):
		_fail(key + ": no stake can be chosen")
		return
	main.ui.begin_game()
	var g = main.ui.game
	var table: Node3D = g.table
	if table == null or main.room.tables[key].node != table:
		_fail(key + ": the game is not played at its table")
		return
	var frames := 0
	var laid := 0
	while is_instance_valid(g) and frames < 2400:
		await wait(1)
		frames += 1
		if not is_instance_valid(g):
			break
		if frames % 6 == 0:
			_decide(key, g, n)
			if not is_instance_valid(g):
				break
		if key == "cards" and g.owed >= 0 and laid == 0:
			laid = 1
			_cards(g, table)
		elif key == "liar" and g.owed >= 0 and frames > 50 and laid < 60:
			laid += 1
			if laid == 60:
				_dice(g, table)
		elif key == "cups" and absf(table.ball.position.x - (g.crate.at[g.crate.ball] - 1.0) * table.STEP) > 0.02:
			_fail("cups: the ball is not under its cup")
		elif key == "rats" and g.told and laid == 0:
			laid = 1
			var ahead := range(5).filter(func(i): return g.track.runners[i].at >= 1.0)
			if ahead != [g.winner]:
				_fail("rats: %s over the line, but %d wins" % [ahead, g.winner])
	if frames >= 2400:
		_fail(key + ": the game does not end")
	if main.st.ahead_today() != int(main.st.s.cr) - 3000:
		_fail("%s: %d¢ in the book, %d¢ in the pocket" % [key, main.st.ahead_today(), int(main.st.s.cr) - 3000])
	var end := "%s %s" % [key, "won" if main.st.s.cr > 3000 else ("even" if main.st.s.cr == 3000 else "lost")]
	ends[end] = ends.get(end, 0) + 1
	main.ui.close_sheet()
	await wait(4)
	_gone("%s to the end" % key)

## Each card on the felt shows its own picture, face up.
func _cards(g, table: Node3D) -> void:
	for h in 2:
		if table.laid[h].size() != g.felt.hands[h].size():
			_fail("cards: %d on the table, %d in the game" % [table.laid[h].size(), g.felt.hands[h].size()])
			return
		for i in table.laid[h].size():
			var face: MeshInstance3D = table.laid[h][i].node.get_child(0)
			var at: Vector3 = (face.material_override if face.material_override else face.mesh.surface_get_material(0)).uv1_offset
			var c: int = roundi((at.x * 1014.0 - 2.0) / 78.0) + 13 * roundi((at.y * 550.0 - 2.0) / 110.0)
			if c != g.felt.hands[h][i]:
				_fail("cards: the table shows card %d, the game counts %d" % [c, g.felt.hands[h][i]])
			var up: float = face.global_basis.y.y
			if up < 0.9 and not (h == 0 and i == 1 and g.felt.covered):
				_fail("cards: card %d of hand %d is not face up (%.2f)" % [i, h, up])

## The faces that lie on top are those that were counted.
func _dice(g, table: Node3D) -> void:
	for side in 2:
		for k in 5:
			var d: Node3D = table.dice[side][k]
			var top := 1
			for n in range(1, 7):
				if (d.global_basis * Dice.SIDES[n]).y > (d.global_basis * Dice.SIDES[top]).y:
					top = n
			var counted: int = [g.tray.theirs, g.tray.mine][side][k]
			if top != counted:
				_fail("dice: %d lies on top, %d is counted" % [top, counted])

func _walk_away(key: String, how: String, frames: int) -> void:
	await _sit(key)
	_press("50¢")
	main.ui.begin_game()
	var g = main.ui.game
	for f in frames:
		await wait(1)
		if f % 6 == 5 and is_instance_valid(g):
			_decide(key, g, 2)
	match how:
		"close":
			main.ui.close_sheet()
			await wait(4)
			_gone("%s, up and away after %d frames" % [key, frames])
			await wait(30)
			_gone("%s, half a minute after leaving at %d frames" % [key, frames])
		"leave":
			main.leave_room()
			await wait(30)
		"title":
			main.to_title()
			await wait(20)
			main.continue_life()
			await wait(3)
	if main.scenes.active or main.ui.game or main.ui.sheet_open() or not main.ui.hud.visible:
		_fail("%s, %s after %d frames: something is left of the game" % [key, how, frames])
	if main.room == null:
		main.enter_room(DEN)
		await wait(4)

## The table is as it was, and the people behind it are back to waiting.
func _gone(what: String) -> void:
	if main.scenes.active or main.scenes.stage or main.ui.sheet_open():
		_fail(what + ": the scene is still on")
	for key in main.room.tables:
		var t: Dictionary = main.room.tables[key]
		if t.crew.any(func(p): return p.has("dealing")):
			_fail("%s: the people at %s still deal" % [what, key])
		if t.node.busy or t.node.me:
			_fail("%s: %s is still being played" % [what, key])
	if main.blocked_for(main.player, main.player.global_position):
		_fail(what + ": the player is stuck")

func _bandits() -> void:
	main.enter_room(CASINO)
	await wait(5)
	var won := 0
	var machines: Array = main.room.stations.filter(func(s): return s.get("stage", {}).has("slot"))
	if machines.size() != 4:
		_fail("%d machines are free" % machines.size())
	for n in 28:
		var s: Dictionary = machines[n % 4]
		var slot: Node3D = main.room.slots[s.stage.slot]
		main.st.s.cr = 3000
		main.st.s.min = 22 * 60.0
		main.st.s.fun = 50.0
		main.player.global_position = s.pos
		main._focus = s.pos
		await wait(4)
		main.interact()
		await wait(12)
		if not _press("Pull the lever"):
			_fail("the lever cannot be pulled")
			return
		var frames := 0
		while main.scenes.active and frames < 400:
			await wait(1)
			frames += 1
			if n % 2 and frames == n * 4:
				main.scenes.skip()
		await wait(3)
		if frames >= 400:
			_fail("the reels never stop")
		var sees: Array = slot.reels.map(func(r): return posmod(roundi(-r.rotation.x / TAU * 8.0 - 0.5), 8))
		var paid := int(main.st.s.cr) - 3000
		won += int(paid > 0)
		if (sees == [0, 0, 0]) != (paid > 0) or sees != slot.shown:
			_fail("the reels show %s and the machine pays %d¢" % [sees, paid])
		if paid < 0:
			var said: String = main.ui.note.to_lower()
			if not said.begins_with(", ".join(sees.map(func(i): return NAMES[i]))):
				_fail("the reels show %s, but it says: %s" % [sees.map(func(i): return NAMES[i]), said])
		main.ui.close_sheet()
		await wait(2)
	print("  28 pulls, %d won" % won)
	main.leave_room() # while somebody else's reels turn
	await wait(60)
