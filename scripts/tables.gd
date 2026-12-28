extends RefCounted
## What is seen while somebody gambles: cards that are dealt, dice under cups, hands that shuffle, rats that run and reels that spin.
## Nothing here decides anything. The games in gambling.gd and the lever in venues.gd do, and these act out the result they are given.
## Every table is built in its own space: the floor is y 0, z points to the player and x to the player's right.
const M := preload("res://scripts/mesh_lib.gd")
const Gambling := preload("res://scripts/gambling.gd")


class Table extends Node3D:
	signal gone # never comes
	var main
	var me: Node3D # the player, while they are at this table
	var crew: Array = [] # the people who run it
	var busy := false # something moves that the player should wait for
	var stand := Vector3(0, 0, 2.2)
	var cam := [Vector3(0, 3.6, 2.4), Vector3(0, 1.4, -0.4)]

	func _ready() -> void:
		build()

	func build() -> void:
		pass

	func open(main_) -> void:
		main = main_
		me = main.player
		me.go(to_global(stand))
		me.face(to_global(Vector3.ZERO))
		var at := places()
		for i in crew.size():
			crew[i].act("")
			crew[i].watch(null)
			if at.size() > i:
				crew[i].go(to_global(at[i]))
			crew[i].face(global_position)

	## Where the crew stands while a game is on.
	func places() -> Array:
		return []

	func shut() -> void:
		for p in crew + ([me] if me else []):
			if is_instance_valid(p):
				p.reach(null)
				p.reach(null, "Left")
				p.lean(Vector3.ZERO, 0.0)
				p.nod(0.0)
				p.act("")
				p.face(null)

	func pause(seconds: float) -> void:
		if is_inside_tree():
			await get_tree().create_timer(seconds, false).timeout
		if not is_inside_tree():
			await gone # somebody has walked away, and nothing goes on here

	## A hand goes to a place on the table, or back to the side with null.
	func hand(who: Node3D, at, side := "Right") -> void:
		if who and is_instance_valid(who):
			who.reach(null if at == null else who.to_local(to_global(at)), side)

	func bow(who: Node3D, at: Vector3, amount: float) -> void:
		if who:
			who.lean(to_global(at), amount)

	## Runs `each` with 0 to 1 over some seconds.
	func over(seconds: float, each: Callable) -> void:
		var tw := create_tween()
		tw.tween_method(each, 0.0, 1.0, seconds)

	func shift(n: Node3D, to: Vector3, seconds: float, lift := 0.0) -> void:
		var from := n.position
		over(seconds, func(u): n.position = from.lerp(to, smoothstep(0.0, 1.0, u)) + Vector3(0, sin(u * PI) * lift, 0))

	func noise(what: String) -> void:
		if main:
			main.audio.tap(what)

	func cheer(who: Node3D, on: bool) -> void:
		who.act("Cheer" if on else "Look around", 1.2)

	const CHIP := ["d02034", "efe8d8", "2a6ac0"]

	func chips(n: int, at: Vector3, parent: Node3D = null) -> Node3D:
		var pile := Node3D.new()
		(parent if parent else self).add_child(pile)
		pile.position = at
		for i in n:
			var c := M.add(pile, M.cylinder(0.09, 0.09, 0.028, 18), M.pbr(Color(CHIP[i % 3]).darkened(0.12), 0.45), Vector3(0.006 * sin(i * 2.4), 0.014 + i * 0.03, 0.006 * cos(i * 1.7)))
			M.add(c, M.cylinder(0.055, 0.055, 0.0295, 14), M.pbr(Color(CHIP[(i + 1) % 3]).darkened(0.12), 0.45), Vector3.ZERO, false)
		return pile

	static func stack(stake: int) -> int:
		return {10: 2, 20: 3, 50: 4, 100: 6, 200: 8}.get(stake, 11)

	## The stake comes back with something on top, comes back alone, or is raked in.
	func settle_chips(bet: Node3D, stake: int, pays: int, bank: Vector3, mine: Vector3) -> void:
		if pays > stake:
			var won := chips(clampi(int(stack(stake) * float(pays - stake) / stake), 1, 16), bank)
			shift(won, bet.position + Vector3(0.24, 0, 0.02), 0.55, 0.06)
			hand(crew[0], bank + Vector3(0, 0.15, 0.1))
			await pause(0.6)
			noise("chips")
			hand(crew[0], null)
			await pause(0.25)
			hand(me, bet.position + Vector3(0.1, 0.2, 0.1))
			hand(me, bet.position + Vector3(-0.2, 0.2, 0.1), "Left")
			await pause(0.35)
			shift(won, mine + Vector3(0.24, 0, 0), 0.4)
		elif pays == stake:
			hand(me, bet.position + Vector3(0, 0.2, 0.1))
			await pause(0.4)
		if pays > 0:
			shift(bet, mine, 0.4)
			hand(me, mine + Vector3(0.1, 0.2, 0))
			hand(me, null, "Left")
			await pause(0.45)
			hand(me, null)
		else:
			hand(crew[0], bet.position + Vector3(0, 0.15, -0.35))
			await pause(0.35)
			shift(bet, bank, 0.5)
			hand(crew[0], bank + Vector3(0, 0.15, 0.1))
			noise("chips")
			await pause(0.55)
			hand(crew[0], null)
		cheer(me, pays > stake)


# ---------- twenty-one ----------
class Printer extends Gambling.Felt:
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
		for c in 52:
			_card(Vector2(c % 13 * 78 + 2, c / 13 * 110 + 2), c, false)
		_card(Vector2(2, 442), 0, true)


class Felt extends Table:
	const TOP := 1.405
	const DECK := Vector3(1.0, TOP + 0.03, -0.7)
	const BET := Vector3(-0.95, TOP, 0.75)
	const SIZE := Vector2(0.4, 0.573)
	var _print: Texture2D
	var laid := [[], []] # the cards on the table: {node, at, yaw, roll}
	var bet: Node3D
	var _hole := 1

	func build() -> void:
		var paper := SubViewport.new()
		paper.size = Vector2i(2028, 1100)
		paper.transparent_bg = true
		paper.disable_3d = true
		paper.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(paper)
		var ink := Printer.new()
		ink.font = get_meta("font")
		ink.size = Vector2(1014, 550)
		paper.add_child(ink)
		_print = paper.get_texture()
		for i in 9:
			_card(0).transform = Transform3D(Basis(Vector3.UP, 0.02 * sin(i * 3.0)) * Basis(Vector3.BACK, PI), DECK + Vector3(0, i * 0.009 - 0.025, 0))
		for p in [[-0.55, 7], [-0.3, 5], [-0.05, 8], [0.2, 4]]:
			chips(p[1], Vector3(p[0], TOP, -1.12))
		cam = [Vector3(0, 4.3, 2.55), Vector3(0, 1.4, -0.5)]
		stand = Vector3(0, 0, 2.2)

	func places() -> Array:
		return [Vector3(0.1, 0, -2.12)]

	func _face(cell: Vector2i) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _print
		m.albedo_color = Color(0.72, 0.72, 0.72)
		m.roughness = 0.9
		m.metallic_specular = 0.1
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.uv1_scale = Vector3(74.0 / 1014.0, 106.0 / 550.0, 1)
		m.uv1_offset = Vector3((cell.x * 78 + 2) / 1014.0, (cell.y * 110 + 2) / 550.0, 0)
		return m

	func _card(c: int) -> Node3D:
		var n := Node3D.new()
		add_child(n)
		var sheet := PlaneMesh.new()
		sheet.size = SIZE
		M.add(n, sheet, _face(Vector2i(c % 13, c / 13)), Vector3(0, 0.002, 0))
		M.add(n, sheet, _face(Vector2i(0, 4)), Vector3(0, -0.002, 0), false).rotation.z = PI
		return n

	func _put(d: Dictionary) -> void:
		d.node.transform = Transform3D(Basis(Vector3.UP, d.yaw) * Basis(Vector3.BACK, d.roll), d.at)

	func _spot(h: int, i: int, n: int) -> Vector3:
		var step := minf(0.45, 1.5 / maxf(1.0, n))
		return Vector3((i - (n - 1) * 0.5) * step, TOP + 0.012 + i * 0.006, -0.42 if h == 0 else 0.62)

	func _travel(d: Dictionary, at: Vector3, yaw: float, roll: float, seconds: float, lift := 0.0) -> void:
		var from := d.duplicate()
		over(seconds, func(u):
			var e := 1.0 - pow(1.0 - u, 2.2)
			d.at = from.at.lerp(at, e) + Vector3(0, sin(u * PI) * lift, 0)
			d.yaw = lerpf(from.yaw, yaw, e)
			d.roll = lerpf(from.roll, roll, smoothstep(0.35, 0.95, u))
			_put(d))

	func start(hands: Array, stake: int) -> void:
		busy = true
		bet = chips(stack(stake), BET + Vector3(0.1, 0, 0.75))
		await pause(0.5)
		hand(me, bet.position + Vector3(0, 0.25, 0.1), "Left")
		await pause(0.3)
		shift(bet, BET, 0.35)
		hand(me, BET + Vector3(0, 0.25, 0.1), "Left")
		noise("chips")
		await pause(0.4)
		hand(me, null, "Left")
		for i in 2:
			for h in [1, 0]:
				await deal(h, hands[h][i], 2, h == 0 and i == 1)
		busy = false

	## The dealer takes a card off the deck and sends it across the felt; it turns over on the way.
	func deal(h: int, c: int, n: int, covered := false) -> void:
		busy = true
		var them: Node3D = crew[0]
		hand(them, DECK + Vector3(0, 0.12, 0), "Left")
		hand(them, DECK + Vector3(-0.1, 0.16, 0.06))
		await pause(0.2)
		var i: int = laid[h].size()
		n = maxi(n, i + 1)
		for k in i:
			_travel(laid[h][k], _spot(h, k, n), laid[h][k].yaw, laid[h][k].roll, 0.25)
		var d := {"node": _card(c), "at": DECK + Vector3(0, 0.07, 0), "yaw": 0.0, "roll": PI}
		laid[h].append(d)
		_put(d)
		noise("card")
		_travel(d, _spot(h, i, n), TAU * (1 if h else 0) + randf_range(-0.05, 0.05), PI if covered else 0.0, 0.46, 0.16)
		hand(them, Vector3(0.25, TOP + 0.2, -0.75 if h == 0 else -0.45))
		await pause(0.48)
		hand(them, DECK + Vector3(-0.15, 0.3, -0.1))
		busy = false

	## The player's finger on the felt: another one.
	func knock() -> void:
		busy = true
		for k in 2:
			hand(me, Vector3(0.62, TOP + 0.05, 1.05))
			await pause(0.16)
			noise("tap")
			hand(me, Vector3(0.62, TOP + 0.22, 1.08))
			await pause(0.12)
		hand(me, null)

	func more(stake: int) -> void:
		busy = true
		var extra := chips(stack(stake), BET + Vector3(0.24, 0, 0.7))
		hand(me, extra.position + Vector3(0, 0.25, 0.1), "Left")
		await pause(0.3)
		shift(extra, BET + Vector3(0.21, 0, 0), 0.35)
		hand(me, BET + Vector3(0.21, 0.25, 0.1), "Left")
		noise("chips")
		await pause(0.4)
		hand(me, null, "Left")
		extra.reparent(bet)

	## The flat hand over the cards: enough. Then the dealer turns the second card.
	func reveal() -> void:
		busy = true
		hand(me, Vector3(-0.3, TOP + 0.2, 1.0))
		await pause(0.25)
		hand(me, Vector3(0.4, TOP + 0.2, 1.0))
		await pause(0.3)
		hand(me, null)
		await uncover()

	func uncover() -> void:
		busy = true
		var d: Dictionary = laid[0][1]
		hand(crew[0], d.at + Vector3(0, 0.12, -0.1))
		await pause(0.35)
		noise("card")
		_travel(d, d.at, d.yaw, 0.0, 0.4, 0.28)
		await pause(0.45)
		hand(crew[0], DECK + Vector3(-0.15, 0.3, -0.1))
		busy = false

	func finish(pays: int, stake: int) -> void:
		busy = true
		hand(crew[0], null, "Left")
		await pause(0.5)
		await settle_chips(bet, stake, pays, Vector3(-0.45, TOP, -0.85), Vector3(-0.75, TOP, 1.2))
		await pause(0.7)


# ---------- liar's dice ----------
class Dice extends Table:
	const TOP := 1.385
	const S := 0.19
	const SIDES := [Vector3.ZERO, Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)]
	const UP := [Vector3.ZERO, Vector3.ZERO, Vector3(-PI / 2, 0, 0), Vector3(0, 0, PI / 2), Vector3(0, 0, -PI / 2), Vector3(PI / 2, 0, 0), Vector3(PI, 0, 0)]
	const PIPS := [[], [[0, 0]], [[-1, -1], [1, 1]], [[-1, -1], [0, 0], [1, 1]], [[-1, -1], [1, 1], [-1, 1], [1, -1]], [[-1, -1], [1, 1], [-1, 1], [1, -1], [0, 0]], [[-1, -1], [1, 1], [-1, 1], [1, -1], [-1, 0], [1, 0]]]
	static var _dots: ArrayMesh
	var cups: Array[Node3D] = []
	var dice := [[], []] # theirs, mine
	var bet: Node3D
	var _bone: StandardMaterial3D

	func build() -> void:
		stand = Vector3(0, 0, 1.68)
		cam = [Vector3(0, 4.05, 2.0), Vector3(0, 1.4, -0.3)]
		_bone = M.pbr(Color("a39b8a"), 0.6)
		for side in 2:
			var cup := Node3D.new()
			add_child(cup)
			cup.position = _home(side)
			var leather := M.pbr(Color(["3a1a14", "2a2030"][side]), 0.6)
			M.add(cup, M.cylinder(0.27, 0.35, 0.44, 28), leather, Vector3(0, 0.22, 0))
			for y in [0.03, 0.4]:
				M.add(cup, M.cylinder(0.36 - y * 0.18, 0.365 - y * 0.18, 0.04, 28), M.pbr(Color("a8803a"), 0.3, 0.8), Vector3(0, y, 0), false)
			cups.append(cup)
			for k in 5:
				var d := _die()
				dice[side].append(d)
				_lay(d, 1 + (k * 2 + side) % 6, _under(side, k), k * 1.3)
		for k in 3:
			chips([5, 3, 6][k], Vector3(-0.85, TOP, -0.35 + k * 0.2))

	func places() -> Array:
		return [Vector3(-0.56, 0, -1.55), Vector3(0.62, 0, -1.6)]

	func _home(side: int) -> Vector3:
		return Vector3(0, TOP, -0.42 if side == 0 else 0.42)

	func _under(side: int, k: int) -> Vector3:
		return _home(side) + Vector3(cos(k * TAU / 5.0) * 0.16, S * 0.5, sin(k * TAU / 5.0) * 0.16)

	func _die() -> Node3D:
		if _dots == null:
			var st := SurfaceTool.new()
			var dot := M.cylinder(0.017, 0.017, 0.004, 12)
			for n in range(1, 7):
				var out: Vector3 = SIDES[n]
				var u := Vector3(0, 0, 1) if absf(out.x) > 0.5 else Vector3(1, 0, 0)
				var v := u.cross(out)
				for p in PIPS[n]:
					st.append_from(dot, 0, Transform3D(Basis(u, out, v), (out * 0.5 + (u * p[0] + v * p[1]) * 0.27) * S + out * 0.0005))
			_dots = st.commit()
		var n := Node3D.new()
		add_child(n)
		for half in 2: # these boxes are open below, so a die is made of two
			M.add(n, M.rounded_box(S, S * 0.5, S, 0.03, 0.02), _bone, Vector3.ZERO).rotation.x = PI * half
		M.add(n, _dots, M.pbr(Color("1a0c10"), 0.6), Vector3.ZERO, false)
		return n

	func _lay(d: Node3D, n: int, at: Vector3, yaw: float) -> void:
		d.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_euler(UP[n]), at)

	## Both cups are shaken and slammed down, and the player looks at what is under theirs.
	func start(theirs: Array, mine: Array, stake: int) -> void:
		busy = true
		bet = chips(stack(stake), Vector3(0.8, TOP, 0.62))
		for p in crew:
			bow(p, Vector3(p.position.x * 0.0 + (-0.3 if p == crew[0] else 0.3), 2.5, -0.7), 0.25)
		await pause(0.5)
		var both := [[crew[0], 0], [me, 1]]
		for b in both:
			hand(b[0], cups[b[1]].position + Vector3(0, 0.5, 0))
		await pause(0.35)
		for row in dice:
			for d in row:
				d.visible = false
		over(1.35, func(u):
			var up := smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.88, 0.97, u))
			for b in both:
				var side: int = b[1]
				var swing := Vector3(sin(u * 44.0 + side) * 0.13, 0.42 + absf(sin(u * 38.0 + side)) * 0.14, cos(u * 31.0 + side) * 0.05) * up
				cups[side].position = _home(side) + swing
				cups[side].rotation = Vector3(0.12 * sin(u * 40.0), 0, 0.22 * cos(u * 44.0 + side)) * up
				hand(b[0], cups[side].position + Vector3(0, 0.5, 0)))
		for k in 6:
			noise("rattle")
			await pause(0.2)
		await pause(0.17)
		noise("slam")
		for side in 2:
			for k in 5:
				dice[side][k].visible = true
				_lay(dice[side][k], [theirs, mine][side][k], _under(side, k), randf() * TAU)
		hand(crew[0], null)
		await pause(0.25)
		await _lift(1, me)
		busy = false

	## The cup goes to the side and the dice into a row.
	func _lift(side: int, who: Node3D) -> void:
		var aside := Vector3(-0.88 if side else 0.88, TOP, _home(side).z + (-0.12 if side else 0.05))
		var from := cups[side].position
		hand(who, from + Vector3(0, 0.5, 0))
		await pause(0.2)
		over(0.5, func(u):
			cups[side].position = from.lerp(aside, smoothstep(0.35, 1.0, u)) + Vector3(0, sin(u * PI) * 0.42, 0)
			hand(who, cups[side].position + Vector3(0, 0.5, 0)))
		await pause(0.28)
		for k in 5:
			var d: Node3D = dice[side][k]
			var to := Vector3((k - 2) * 0.255 + 0.1 * (1 if side else -1), TOP + S * 0.5, _home(side).z + (0.06 if side else 0.04))
			var a := d.position
			var turn := d.basis.get_rotation_quaternion()
			var yaw := randf_range(-0.12, 0.12)
			var want: Quaternion = (Basis(Vector3.UP, yaw) * Basis.from_euler(UP[int(d.get_meta("n", 1))])).get_rotation_quaternion()
			over(0.35, func(u):
				d.position = a.lerp(to, smoothstep(0.0, 1.0, u))
				d.basis = Basis(turn.slerp(want, smoothstep(0.0, 1.0, u))))
		await pause(0.36)
		hand(who, null)

	## Whoever names a number knocks on the table.
	func bid(mine: bool) -> void:
		var who: Node3D = me if mine else crew[1]
		var at := Vector3(0.42, TOP, 0.95) if mine else Vector3(0.42, TOP, -0.72)
		if not mine:
			crew[0].watch(crew[1])
			crew[1].watch(me)
		for k in 2:
			hand(who, at + Vector3(0, 0.06, 0))
			await pause(0.15)
			noise("tap")
			hand(who, at + Vector3(0, 0.24, 0))
			await pause(0.13)
		hand(who, null)

	## Somebody has said it: the other cup comes up too, and the dice that were meant light up.
	func call_out(mine: bool, shine: int) -> void:
		busy = true
		var who: Node3D = me if mine else crew[1]
		hand(who, Vector3(0, TOP + 0.9, -0.55 if mine else 0.3))
		noise("slam")
		await pause(0.45)
		hand(who, null)
		await _lift(0, crew[0])
		var lit := M.pbr(Color("d08a10"), 0.6, 0.0, 0.1)
		for row in dice:
			for d in row:
				if d.get_meta("n") == shine:
					for half in 2:
						d.get_child(half).material_override = lit
					shift(d, d.position, 0.3, 0.16)
					noise("tap")
					await pause(0.16)

	func finish(pays: int, stake: int) -> void:
		busy = true
		for p in crew:
			p.watch(me)
		await pause(0.6)
		crew[1].act("Laugh" if pays == 0 else "Look around")
		await settle_chips(bet, stake, pays, Vector3(0.62, TOP, -0.55), Vector3(0.62, TOP, 0.92))
		await pause(0.5)


# ---------- three cups ----------
class Shells extends Table:
	const TOP := 1.355
	const STEP := 0.4
	var cups: Array[Node3D] = []
	var ball: Node3D
	var pile: Node3D
	var _pushed := []
	var _tall := 0 # how many chips lie on the pile

	func build() -> void:
		stand = Vector3(0, 0, 1.28)
		cam = [Vector3(0, 3.5, 1.75), Vector3(0, 1.45, -0.2)]
		for i in 3:
			var cup := Node3D.new()
			add_child(cup)
			cup.position = _place(i, 0.0, 0.0)
			var tin := M.pbr(Color("8c929c"), 0.32, 0.75)
			M.add(cup, M.cylinder(0.105, 0.15, 0.32, 28), tin, Vector3(0, 0.16, 0))
			M.add(cup, M.cylinder(0.157, 0.16, 0.025, 28), tin, Vector3(0, 0.013, 0), false)
			M.add(cup, M.cylinder(0.12, 0.123, 0.02, 28), M.pbr(Color("b4232e"), 0.4), Vector3(0, 0.24, 0), false)
			cups.append(cup)
		ball = M.add(self, M.sphere(0.07), M.pbr(Color("e01c2c"), 0.3), Vector3(0.2, TOP + 0.07, 0.36))

	func places() -> Array:
		return [Vector3(0, 0, -0.92)]

	func _place(at: float, ahead: float, up: float) -> Vector3:
		return Vector3((at - 1.0) * STEP, TOP + up * 0.4, -0.02 + ahead * 0.2)

	func start(stake: int) -> void:
		_tall = stack(stake)
		pile = chips(_tall, Vector3(0.52, TOP, 0.42))
		for p in crew:
			bow(p, Vector3(0, 2.5, -0.35), 0.2)

	## Where the game says that everything is. `held` are the cups under his hands.
	func sync(at: Array, ahead: Array, up: Array, under: int, held: Array) -> void:
		for i in 3:
			cups[i].position = _place(at[i], ahead[i], up[i])
			cups[i].rotation.x = -0.5 * up[i]
		var b := _place(at[under], ahead[under], 0.0)
		ball.position = b + Vector3(0, 0.07, 0)
		if held.is_empty():
			if _pushed:
				hand(crew[0], null)
				hand(crew[0], null, "Left")
		else:
			var a: int = held[0]
			var c: int = held[-1]
			if a == c:
				hand(crew[0], cups[a].position + Vector3(0, 0.36, -0.05))
				if _pushed.size() > 1:
					hand(crew[0], null, "Left")
			else: # his right hand is on the player's left
				var first := a if cups[a].position.x + (0.001 if a < c else 0.0) < cups[c].position.x else c
				if _pushed.size() > 1 and held[0] == _pushed[2] and held[-1] == _pushed[3]:
					first = _pushed[0] # hands do not change cups half way
				var second := c if first == a else a
				hand(crew[0], cups[first].position + Vector3(0, 0.36, -0.05))
				hand(crew[0], cups[second].position + Vector3(0, 0.36, -0.05), "Left")
				_pushed = [first, second, held[0], held[-1]]
				return
		_pushed = held.duplicate()

	func point(place: int) -> void:
		hand(me, _place(place, 0.0, 0.0) + Vector3(0, 0.38, 0.12))
		noise("tap")
		await pause(0.5)
		hand(me, null)

	## The money for the round that was won is laid on top.
	func grow(n: int) -> void:
		noise("chips")
		var more := chips(n, pile.position + Vector3(-0.35, 0.3, -0.5))
		shift(more, pile.position + Vector3(0, 0.03 * _tall, 0), 0.4, 0.1)
		_tall += n
		await pause(0.55)
		more.reparent(pile)

	func finish(pays: int, stake: int) -> void:
		busy = true
		await settle_chips(pile, stake, mini(pays, stake), Vector3(0.45, TOP, -0.45), Vector3(0.52, TOP, 0.55))
		cheer(me, pays > stake)
		await pause(0.6)


# ---------- the rats ----------
class Ring extends Table:
	const FLOOR := 0.72
	const LAPS := 2.0
	const START := PI / 2 # the white line, on the near side
	const COATS := ["b0a89c", "c87a5a", "7a8ac0", "8ab07a", "c090b8"]
	var rats: Array[Node3D] = []
	var names: Array[Label3D] = []
	var _t := 0.0
	var _on := false
	var _done := {}
	var _last := [0.0, 0.0, 0.0, 0.0, 0.0]

	func build() -> void:
		stand = Vector3(-3.0, 0, 0.3)
		cam = [Vector3(-0.35, 4.75, 3.4), Vector3(-0.2, 0.75, 0.0)]
		for k in 5:
			rats.append(_rat(COATS[k]))
			var l := Label3D.new()
			l.font = get_meta("font")
			l.font_size = 56
			l.pixel_size = 0.0036
			l.modulate = Color(COATS[k])
			l.outline_modulate = Color("120c0a")
			l.outline_size = 14
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.visible = false
			add_child(l)
			names.append(l)
		M.add(self, M.rounded_box(0.2, 0.06, 0.16, 0.04, 0.02), M.pbr(Color("c89048"), 0.9), _on_track(2, START + 0.62)).rotation.y = 0.4 # the biscuit

	func _rat(c: String) -> Node3D:
		var rat := Node3D.new()
		add_child(rat)
		rat.scale = Vector3.ONE * 1.35
		var coat := M.pbr(Color(c).darkened(0.1), 0.95)
		var pink := M.pbr(Color("c88a88"), 0.8)
		var body := Node3D.new()
		rat.add_child(body)
		body.position.y = 0.075
		M.add(body, M.sphere(1.0), coat, Vector3(0, 0.005, -0.03)).scale = Vector3(0.075, 0.075, 0.15)
		M.add(body, M.sphere(1.0), coat, Vector3(0, 0.015, 0.09), false).scale = Vector3(0.058, 0.06, 0.09)
		M.add(body, M.sphere(1.0), coat, Vector3(0, 0.03, 0.18), false).scale = Vector3(0.043, 0.042, 0.075)
		M.add(body, M.sphere(0.011), pink, Vector3(0, 0.025, 0.255), false)
		for s in [-1.0, 1.0]:
			M.add(body, M.sphere(1.0), pink, Vector3(s * 0.038, 0.075, 0.145), false).scale = Vector3(0.028, 0.03, 0.01)
			M.add(body, M.sphere(0.009), M.neon(Color("60f0ff"), 1.2), Vector3(s * 0.032, 0.045, 0.212), false)
		var tail: Node3D = body
		for k in 4:
			var link := Node3D.new()
			link.name = "Tail"
			link.position = Vector3(0, 0, -0.17 if k == 0 else -0.075)
			tail.add_child(link)
			M.add(link, M.capsule(0.011 - k * 0.0018, 0.095), pink, Vector3(0, 0, -0.037), false).rotation.x = PI / 2
			tail = link
		for k in 4:
			var leg := Node3D.new()
			leg.name = "Leg%d" % k
			leg.position = Vector3(0.05 * (1 if k % 2 else -1), 0.065, 0.1 if k < 2 else -0.1)
			rat.add_child(leg)
			M.add(leg, M.capsule(0.014, 0.075), pink, Vector3(0, -0.03, 0), false)
			M.add(leg, M.sphere(1.0), pink, Vector3(0, -0.06, 0.015), false).scale = Vector3(0.014, 0.008, 0.026)
		return rat

	func _on_track(lane: int, a: float) -> Vector3:
		return Vector3(cos(a) * (1.5 + 0.2 * lane), FLOOR, sin(a) * (0.86 + 0.155 * lane))

	func _pose(k: int, a: float, pace: float) -> void:
		var rat := rats[k]
		var way := _on_track(k, a + 0.02) - _on_track(k, a)
		rat.position = _on_track(k, a)
		rat.rotation.y = atan2(way.x, way.z)
		var gait := _t * 26.0 + k * 1.7
		var go := clampf(pace * 1.2, 0.0, 1.0)
		var body: Node3D = rat.get_child(0)
		body.position.y = 0.075 + absf(sin(gait * 0.5)) * 0.022 * go
		body.rotation.x = 0.1 * sin(gait * 0.5) * go
		var tail := body.get_node_or_null("Tail")
		var j := 0
		while tail:
			tail.rotation.y = (0.16 + 0.1 * go) * sin(_t * (3.0 + 8.0 * go) - j * 0.8 + k)
			tail = tail.get_node_or_null("Tail")
			j += 1
		for n in 4:
			rat.get_node("Leg%d" % n).rotation.x = sin(gait * 0.5 + (0.0 if n < 2 else PI * 0.8) + (n % 2) * 0.5) * 0.95 * go

	func _process(dt: float) -> void:
		_t += dt
		if _on:
			return
		for k in 5: # practice
			_pose(k, _t * (0.7 + 0.06 * ((k * 3) % 5)) + k * 1.1, 0.6)

	func open(main_) -> void:
		super(main_)
		me.face(to_global(Vector3(0, 0, 0.0)))

	## They come to the line, and everybody learns their names.
	func start(runners: Array) -> void:
		_on = true
		for k in 5:
			names[k].text = runners[k].n
			names[k].visible = true
			_pose(k, START - 0.07, 0.0)
			names[k].pixel_size = 0.0027 # side by side in front of their noses
			names[k].position = _on_track(2, START - 0.07) + Vector3(-0.72, 0.12, (k - 2) * 0.24)

	func _tag(k: int) -> void:
		names[k].position = rats[k].position + Vector3(0, 0.42 + 0.0 * k, 0)

	func choose(k: int, _stake: int) -> void:
		var glow := M.add(rats[k], M.torus(0.17, 0.2), M.neon(Color("ffc04d"), 1.6), Vector3(0, 0.012, 0.02), false)
		glow.scale.z = 1.5
		for i in 5:
			names[i].visible = i == k
			names[i].pixel_size = 0.0036
		noise("slam")

	func wait() -> void:
		for k in 5:
			_pose(k, START - 0.07, 0.12 + 0.1 * sin(_t * 2.0 + k * 2.0))

	## at: how much of the way each has run, 0 to 1.
	func sync(runners: Array, dt: float) -> void:
		for k in 5:
			var u: float = runners[k].at
			var a := START - 0.07 + u * (LAPS * TAU + 0.07)
			var pace := clampf((u - _last[k]) / maxf(dt, 0.001) * 6.0, 0.0, 1.0)
			_last[k] = u
			if u >= 1.0: # over the line, and on to the biscuit in the order they came
				if not _done.has(k):
					_done[k] = [_done.size(), _t]
				var goal: float = 0.52 - 0.13 * _done[k][0]
				var v := 1.0 - exp(-(_t - _done[k][1]) * 4.0)
				a += goal * v
				pace = 1.0 - v
			_pose(k, a, pace)
			_tag(k)

	func finish(first: int, won: bool) -> void:
		names[first].visible = true
		hand(me, null)
		cheer(me, won)
		noise("win" if won else "slam")


# ---------- one-armed bandits ----------
class Strip extends Control:
	## The eight pictures of a reel, from top to bottom.
	const NAMES := ["seven", "cherry", "bell", "lemon", "bar", "thumbprint", "clover", "diamond"]
	var font: Font

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 256, 2048), Color("e9e0cc"))
		for i in 8:
			var m := Vector2(128, 128 + i * 256)
			draw_line(m + Vector2(-128, 128), m + Vector2(128, 128), Color("b8a888"), 3.0)
			match NAMES[i]:
				"seven":
					var p := PackedVector2Array([m + Vector2(-70, -88), m + Vector2(76, -88), m + Vector2(76, -52), m + Vector2(8, 90), m + Vector2(-42, 90), m + Vector2(22, -44), m + Vector2(-70, -44)])
					draw_colored_polygon(p, Color("c00c1c"))
					p.append(p[0])
					draw_polyline(p, Color("e8a820"), 9.0, true)
				"cherry":
					for s in [[-42, 44], [40, 56]]:
						draw_line(m + Vector2(18, -84), m + Vector2(s[0], s[1]), Color("3a6a20"), 8.0, true)
						draw_circle(m + Vector2(s[0], s[1]), 40, Color("b80820"), true, -1.0, true)
						draw_circle(m + Vector2(s[0] - 13, s[1] - 14), 9, Color("ffa0a8"), true, -1.0, true)
					draw_colored_polygon(PackedVector2Array([m + Vector2(18, -84), m + Vector2(52, -104), m + Vector2(92, -78), m + Vector2(54, -62)]), Color("3a8a2a"))
				"bell":
					draw_circle(m + Vector2(0, -28), 50, Color("e0a010"), true, -1.0, true)
					draw_colored_polygon(PackedVector2Array([m + Vector2(-50, -28), m + Vector2(50, -28), m + Vector2(60, 34), m + Vector2(84, 58), m + Vector2(-84, 58), m + Vector2(-60, 34)]), Color("e0a010"))
					draw_circle(m + Vector2(0, 72), 17, Color("8a5a08"), true, -1.0, true)
					draw_circle(m + Vector2(0, -84), 12, Color("8a5a08"), true, -1.0, true)
					draw_line(m + Vector2(-28, -40), m + Vector2(-36, 26), Color("fff0a0"), 10.0, true)
				"lemon":
					draw_set_transform(m, -0.4, Vector2(1.3, 0.92))
					draw_circle(Vector2.ZERO, 62, Color("e8cc10"), true, -1.0, true)
					draw_circle(Vector2(62, 0), 15, Color("e8cc10"), true, -1.0, true)
					draw_circle(Vector2(-62, 0), 15, Color("e8cc10"), true, -1.0, true)
					draw_circle(Vector2(-18, -24), 13, Color("fff6a0"), true, -1.0, true)
					draw_set_transform(Vector2.ZERO)
				"bar":
					for k in 2:
						draw_rect(Rect2(m + Vector2(-96, -66 + k * 70), Vector2(192, 60)), Color("181420"))
						draw_string(font, m + Vector2(-96, -17 + k * 70), "BAR", HORIZONTAL_ALIGNMENT_CENTER, 192, 54, Color("f0b830"))
				"thumbprint":
					for k in 6:
						draw_set_transform(m, 0.15, Vector2(0.75, 1.0))
						draw_arc(Vector2(0, k * 3.0), 14.0 + k * 14.0, -PI * 1.12, PI * (0.12 + 0.05 * (k % 3)), 40, Color("5a4a62", 0.85), 7.0, true)
						draw_line(Vector2(-13 - k * 14.0, k * 3.0 + 8), Vector2(-11 - k * 13.0, 70), Color("5a4a62", 0.7), 7.0, true)
					draw_set_transform(Vector2.ZERO)
				"clover":
					draw_line(m, m + Vector2(22, 96), Color("1a6a30"), 12.0, true)
					for s in [Vector2(-38, -38), Vector2(38, -38), Vector2(-38, 34), Vector2(38, 34)]:
						draw_circle(m + s, 41, Color("1f8a3c"), true, -1.0, true)
						draw_line(m, m + s * 1.3, Color("58c070"), 5.0, true)
				"diamond":
					draw_colored_polygon(PackedVector2Array([m + Vector2(-48, -66), m + Vector2(48, -66), m + Vector2(88, -20), m + Vector2(0, 88), m + Vector2(-88, -20)]), Color("2a9ad0"))
					draw_colored_polygon(PackedVector2Array([m + Vector2(-30, -20), m + Vector2(30, -20), m + Vector2(0, 88)]), Color("8adcf4"))
					draw_colored_polygon(PackedVector2Array([m + Vector2(-48, -66), m + Vector2(0, -66), m + Vector2(-30, -20), m + Vector2(-88, -20)]), Color("b4ecfa"))


## One machine. z points at whoever plays it.
class Slot extends Node3D:
	signal gone # never comes
	const R := 0.46
	const LEVER := Vector3(0.76, 1.72, 0.1)
	static var _drum: ArrayMesh
	var reels: Array[Node3D] = []
	var arm: Node3D
	var lamps: Array[StandardMaterial3D] = []
	var glow: StandardMaterial3D
	var audio
	var spinning := false
	var _turning: Array[Tween] = []
	var shown := [] # what the reels stopped on, or will
	var party := 0.0 # seconds of lights and coins left
	var _t := 0.0
	var _hue := Color.WHITE

	## The curved outside of a reel, a third of a metre wide, with the strip once around it.
	static func drum() -> ArrayMesh:
		if _drum == null:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 48:
				for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					var v: float = (i + c[1]) / 48.0
					var out := Vector3(0, -sin(v * TAU), cos(v * TAU)) # picture after picture goes down the front
					st.set_uv(Vector2(c[0], v))
					st.set_normal(out)
					st.add_vertex(out * R + Vector3((c[0] - 0.5) * 0.33, 0, 0))
			_drum = st.commit()
		return _drum

	func build(strip: Texture2D, tint: Color) -> void:
		_hue = tint
		_t = randf() * 9.0
		var paper := StandardMaterial3D.new()
		paper.albedo_texture = strip
		paper.albedo_color = Color(0.75, 0.75, 0.75)
		paper.roughness = 0.5
		paper.cull_mode = BaseMaterial3D.CULL_DISABLED
		paper.emission_enabled = true
		paper.emission_texture = strip
		paper.emission_energy_multiplier = 0.22
		for k in 3:
			var reel := Node3D.new()
			add_child(reel)
			reel.position = Vector3((k - 1) * 0.345, 2.15, 0.0)
			M.add(reel, drum(), paper, Vector3.ZERO, false)
			reels.append(reel)
			_turn(k, picture([0, 1, 2, 3, 6].pick_random()))
		var steel := M.pbr(Color("a8a4a0"), 0.25, 0.9)
		var gold := M.pbr(Color("b8862a"), 0.28, 0.85)
		for s in [-1.0, 1.0]: # the frame around the window
			M.add(self, M.rounded_box(0.07, 0.8, 0.2, 0.02, 0.01), gold, Vector3(s * 0.56, 1.75, 0.41))
			M.add(self, M.rounded_box(1.19, 0.09, 0.2, 0.02, 0.01), gold, Vector3(0, 2.105 + s * 0.355, 0.41))
			M.add(self, M.rounded_box(0.014, 0.62, 0.17, 0.004, 0.002), steel, Vector3(s * 0.1725, 1.84, 0.39), false)
			var mark := M.add(self, M.cylinder(0.0, 0.035, 0.08, 3), M.neon(Color("ff3040"), 2.0), Vector3(s * 0.555, 2.15, 0.53), false)
			mark.rotation.z = s * PI / 2
		arm = Node3D.new()
		add_child(arm)
		arm.position = LEVER
		M.add(self, M.cylinder(0.1, 0.1, 0.12, 20), steel, LEVER + Vector3(-0.05, 0, 0)).rotation.z = PI / 2
		M.add(arm, M.cylinder(0.022, 0.03, 0.78, 12), steel, Vector3(0.03, 0.39, 0))
		M.add(arm, M.sphere(0.085), M.pbr(Color("d01424"), 0.2, 0.0, 0.15), Vector3(0.03, 0.82, 0))
		arm.rotation.x = 0.12
		for k in 2:
			lamps.append(M.neon(Color("ffd890"), 2.0).duplicate())
		for b in 7:
			M.add(self, M.sphere(0.05), lamps[b % 2], Vector3(-0.6 + b * 0.2, 2.98, 0.2), false)
		glow = M.neon(tint, 1.6).duplicate()
		M.add(self, M.rounded_box(1.0, 0.22, 0.05, 0.04, 0.01), glow, Vector3(0, 2.6, 0.33), false)

	func _process(dt: float) -> void:
		_t += dt
		party = maxf(0.0, party - dt)
		var quick := 11.0 if party > 0.0 else (5.0 if spinning else 1.1)
		for k in 2:
			lamps[k].emission_energy_multiplier = 4.0 if int(_t * quick) % 2 == k else 0.5
		glow.emission_energy_multiplier = 1.5 + (2.2 * absf(sin(_t * 9.0)) if party > 0.0 else 0.25 * sin(_t * 1.7))

	static func picture(i: int) -> float:
		return -(i + 0.5) / 8.0 * TAU

	func _turn(k: int, a: float) -> void:
		reels[k].rotation.x = a

	func knob() -> Vector3:
		return arm.global_transform * Vector3(0.03, 0.86, 0)

	func pause(seconds: float) -> void:
		if is_inside_tree():
			await get_tree().create_timer(seconds, false).timeout
		if not is_inside_tree():
			await gone # somebody has walked away, and nothing goes on here

	func _tap(what: String) -> void:
		if audio and is_instance_valid(audio):
			audio.tap(what)

	## Somebody's right hand brings the lever down and lets it spring back.
	func pull(who: Node3D) -> void:
		who.reach(who.to_local(knob()))
		await pause(0.55)
		_tap("lever")
		var tw := create_tween()
		tw.tween_method(func(a):
			arm.rotation.x = a
			if is_instance_valid(who):
				who.reach(who.to_local(knob())), 0.12, 1.25, 0.38).set_trans(Tween.TRANS_SINE)
		await pause(0.42)
		tw = create_tween()
		tw.tween_property(arm, "rotation:x", 0.12, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if is_instance_valid(who):
			who.reach(null)

	## Three pictures: sevens for a win, anything but three of a kind otherwise.
	static func faces(win: bool) -> Array:
		if win:
			return [0, 0, 0]
		var out := [0, 0, randi_range(1, 7)] if randf() < 0.3 else [randi() % 8, randi() % 8, randi() % 8]
		while out[0] == out[1] and out[1] == out[2]:
			out[2] = randi() % 8
		return out

	func is_winner() -> bool:
		return shown == [0, 0, 0]

	## Straight to the end, for whoever does not want to wait.
	func hurry(faces: Array) -> void:
		for tw in _turning:
			tw.kill()
		_turning.clear()
		shown = faces.duplicate()
		for k in 3:
			_turn(k, picture(faces[k]))

	## Turns the reels until they show these three pictures. They stop from left to right, and the last one takes its time when it matters.
	func spin(faces: Array) -> float:
		spinning = true
		_turning.clear()
		shown = faces.duplicate()
		var close: bool = faces[0] == faces[1]
		var last := 0.0
		for k in 3:
			var long: float = 1.25 + 0.55 * k + (0.9 if k == 2 and close else 0.0)
			var from := reels[k].rotation.x
			var to := picture(faces[k])
			while to < from + TAU * (2.6 + k * 1.1):
				to += TAU
			var tw := create_tween()
			_turning.append(tw)
			tw.tween_method(func(u):
				var e: float = u * 1.18 - 0.18 * pow(u, 6.5) if u < 1.0 else 1.0
				var bounce := sin(clampf((u - 0.93) / 0.07, 0.0, 1.0) * PI) * 0.07
				_turn(k, lerpf(from, to, minf(e, 1.0)) + bounce), 0.0, 1.0, long)
			tw.tween_callback(func():
				_turn(k, picture(faces[k]))
				_tap("stop"))
			last = long
		_whirr(last)
		return last

	func _whirr(seconds: float) -> void:
		while seconds > 0.1:
			_tap("tick")
			await pause(0.075)
			seconds -= 0.075
		spinning = false

	## Lights, a bell and coins into the tray.
	func jackpot(n := 22) -> void:
		party = 3.2
		var gold := M.pbr(Color("e0a828"), 0.25, 0.85, 0.12)
		for i in n:
			var coin := M.add(self, M.cylinder(0.045, 0.045, 0.012, 14), gold, Vector3(0, 1.72, 0.55), false)
			var to := Vector3(randf_range(-0.48, 0.48), 1.47 + 0.012 * (i / 4), randf_range(0.5, 0.72))
			var spin_ := Vector3(randf_range(-9, 9), randf_range(-4, 4), randf_range(-9, 9))
			var from := coin.position
			var up := randf_range(0.12, 0.42)
			var tw := create_tween()
			tw.tween_method(func(u):
				coin.position = from.lerp(to, u) + Vector3(0, 4.0 * up * u * (1.0 - u), 0.12 * sin(u * PI))
				coin.rotation = spin_ * (1.0 - u), 0.0, 1.0, 0.5)
			if i % 2 == 0:
				_tap("coin")
			await pause(0.07)

	func clear() -> void:
		for c in get_children():
			if c is MeshInstance3D and c.mesh is CylinderMesh and c.mesh.height == 0.012:
				c.queue_free()
