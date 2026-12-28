extends RefCounted
## Nine minigames. Each is a Control that builds itself inside the sheet and reports once.


class Game extends VBoxContainer:
	var main
	var st
	var title := ""
	var how := "" # the goal
	var keys := "" # what to press
	var ends := "" # the time there is, and what is won or lost
	var back := ""
	var over := false
	var aside := false # the panel leaves the left half free
	var status: Label

	func _init(m) -> void:
		main = m
		st = m.st
		add_theme_constant_override("separation", 8)
		status = Label.new()
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status.add_theme_color_override("font_color", Color("ffc04d"))

	func btn(text: String, cb: Callable, parent: Node, size := Vector2(0, 52)) -> Button:
		var b := Button.new()
		b.text = text
		b.custom_minimum_size = size
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		b.pressed.connect(cb)
		parent.add_child(b)
		return b

	func grid(cols: int) -> GridContainer:
		var g := GridContainer.new()
		g.columns = cols
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		add_child(g)
		return g

	## Says what the game is about: the four texts above. The instruction screen (`show_game` in ui.gd) shows them before anything
	## begins, so this must neither cost nor decide anything.
	func brief() -> void:
		pass

	## The game begins: takes what it costs and builds the board.
	func setup() -> void:
		pass

	func key(_code: int) -> void:
		pass

	## An ordinary result without playing, for when minigames are switched off. Called right after setup.
	func auto() -> void:
		pass

	## Called when the player leaves early.
	func quit() -> void:
		pass

	func digit(code: int) -> int:
		if code >= KEY_1 and code <= KEY_9:
			return code - KEY_0
		if code >= KEY_KP_1 and code <= KEY_KP_9:
			return code - KEY_KP_0
		return 0

	func done(head: String, text: String, good: bool) -> void:
		if over:
			return
		over = true
		main.finish_game(head, text, good, back)


## Netrun games share their stakes.
class Hack extends Game:
	var pay := 0
	var spare := false

	func begin(base: int) -> void:
		back = "den"
		pay = main.venues.hack_pay(base)
		spare = st.friend("kaz")
		st.pass_time(60)
		st.add_need("energy", -10)

	## Three quarters of the pay, or all of it with help from Kaz. The menu says so beforehand.
	func auto() -> void:
		pay = main.venues.auto_hack(pay)
		win()

	func win() -> void:
		if over:
			return
		st.s.cr += pay
		st.add_need("fun", 12)
		done("Access granted", "You pull the files. +%d¢.%s" % [pay, st.train("tech", 0.4)], true)

	func lose() -> void:
		if over:
			return
		st.add_need("fun", -12)
		st.s.cr = maxi(0, int(st.s.cr) - 20)
		done("Traced", "The system noticed you. You lose 20¢ scrubbing your trail.", false)

	func forgive() -> bool:
		if not spare:
			return false
		spare = false
		status.text = "Kaz's trick absorbs the error."
		return true

	func quit() -> void:
		st.add_need("fun", -6)


class Sequence extends Hack:
	var seq: Array[int] = []
	var buttons: Array[Button] = []
	var t := -0.6
	var shown := 0
	var at := 0
	var ready_for_input := false

	func brief() -> void:
		title = "Sequence breach"
		how = "Six nodes light up one after the other. Repeat them in the same order."
		keys = "Click the nodes, or press 1 to 9."
		ends = "As long as you like, but one wrong node and they trace you, which costs 20¢."

	func setup() -> void:
		begin(95)
		for i in 6:
			seq.append(randi() % 9)
		var g := grid(3)
		for i in 9:
			buttons.append(btn(str(i + 1), press.bind(i), g, Vector2(0, 72)))
		add_child(status)
		status.text = "Watch."

	func flash(i: int) -> void:
		var b := buttons[i]
		b.modulate = Color(3.0, 1.0, 1.8)
		b.create_tween().tween_property(b, "modulate", Color.WHITE, 0.4)
		main.audio.beep(300 + i * 70)

	func _process(dt: float) -> void:
		if ready_for_input or over:
			return
		t += dt
		if shown < seq.size() and t >= shown * 0.52:
			flash(seq[shown])
			shown += 1
		if t >= seq.size() * 0.52:
			ready_for_input = true
			status.text = "Repeat it. 0 / 6"

	func press(i: int) -> void:
		if not ready_for_input or over:
			return
		flash(i)
		if i == seq[at]:
			at += 1
			status.text = "Repeat it. %d / 6" % at
			if at == 6:
				win()
		elif not forgive():
			lose()

	func key(code: int) -> void:
		var d := digit(code)
		if d:
			press(d - 1)


class Tile extends Button:
	var mask := 0
	var lit := false

	func _draw() -> void:
		var c := size * 0.5
		var col := Color("5dff8a") if lit else Color("6d66a8")
		var ends := [Vector2(c.x, 4), Vector2(size.x - 4, c.y), Vector2(c.x, size.y - 4), Vector2(4, c.y)]
		for i in 4:
			if mask & (1 << i):
				draw_line(c, ends[i], col, 9.0, true)
		draw_circle(c, 4.5, col)


class Circuit extends Hack:
	const N := 5
	const DIRS := [[Vector2i(0, -1), 1, 4], [Vector2i(1, 0), 2, 8], [Vector2i(0, 1), 4, 1], [Vector2i(-1, 0), 8, 2]]
	var masks: Array[int] = []
	var tiles: Array[Tile] = []
	var r0 := 0
	var r1 := 0
	var left := 75.0
	var solved := -1.0

	func brief() -> void:
		title = "Circuit reroute"
		how = "Turn the tiles until the signal runs from the left arrow to the right arrow."
		keys = "Click a tile to turn it."
		ends = "75 seconds until they trace you, which costs 20¢."

	func setup() -> void:
		begin(140)
		r0 = randi() % N
		var path: Array[Vector2i] = []
		_walk(Vector2i(0, r0), path, {})
		r1 = path[-1].y
		for i in N * N:
			masks.append([3, 6, 12, 9, 5, 10].pick_random())
		for i in path.size():
			var p := path[i]
			var a := 8 if i == 0 else _bit(p, path[i - 1])
			var b := 2 if i == path.size() - 1 else _bit(p, path[i + 1])
			masks[p.y * N + p.x] = a | b
		for k in N * N:
			for n in randi() % 4:
				masks[k] = _rot(masks[k])
		while _solved():
			masks[r0 * N] = _rot(masks[r0 * N])
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(row)
		row.add_child(_ports(r0))
		var g := GridContainer.new()
		g.columns = N
		row.add_child(g)
		for k in N * N:
			var b := Tile.new()
			b.custom_minimum_size = Vector2(62, 62)
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(press.bind(k))
			g.add_child(b)
			tiles.append(b)
		row.add_child(_ports(r1))
		add_child(status)
		paint()

	func _ports(at: int) -> VBoxContainer:
		var v := VBoxContainer.new()
		for r in N:
			var l := Label.new()
			l.text = "▶" if r == at else ""
			l.custom_minimum_size = Vector2(18, 62)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_color_override("font_color", Color("5dff8a"))
			v.add_child(l)
		return v

	func _walk(p: Vector2i, path: Array[Vector2i], seen: Dictionary) -> bool:
		path.append(p)
		seen[p] = true
		if p.x == N - 1:
			return true
		var d := DIRS.duplicate()
		d.shuffle()
		for e in d:
			var q: Vector2i = p + e[0]
			if q.x >= 0 and q.x < N and q.y >= 0 and q.y < N and not seen.has(q):
				if _walk(q, path, seen):
					return true
		path.pop_back()
		seen.erase(p)
		return false

	func _bit(a: Vector2i, b: Vector2i) -> int:
		for e in DIRS:
			if a + e[0] == b:
				return e[1]
		return 0

	func _rot(v: int) -> int:
		return ((v << 1) | (v >> 3)) & 15

	func _flow() -> Dictionary:
		var lit := {}
		if not masks[r0 * N] & 8:
			return lit
		var q: Array[Vector2i] = [Vector2i(0, r0)]
		lit[r0 * N] = true
		while q.size():
			var p: Vector2i = q.pop_back()
			for e in DIRS:
				var n: Vector2i = p + e[0]
				if n.x < 0 or n.x >= N or n.y < 0 or n.y >= N or lit.has(n.y * N + n.x):
					continue
				if masks[p.y * N + p.x] & e[1] and masks[n.y * N + n.x] & e[2]:
					lit[n.y * N + n.x] = true
					q.append(n)
		return lit

	func _solved() -> bool:
		return _flow().has(r1 * N + N - 1) and masks[r1 * N + N - 1] & 2 != 0

	func paint() -> void:
		var lit := _flow()
		for k in N * N:
			tiles[k].mask = masks[k]
			tiles[k].lit = lit.has(k)
			tiles[k].queue_redraw()
		if _solved() and solved < 0:
			solved = 0.35

	func press(k: int) -> void:
		if over or solved >= 0:
			return
		masks[k] = _rot(masks[k])
		main.audio.beep(420, 0.05)
		paint()

	func _process(dt: float) -> void:
		if over:
			return
		if solved >= 0:
			solved -= dt
			if solved <= 0:
				win()
			return
		left -= dt
		status.text = "%ds until the trace" % ceili(left)
		if left <= 0:
			lose()


class Cipher extends Hack:
	var code := []
	var guess := []
	var tries := 7
	var history: Label
	var current: Label
	var wait := -1.0

	func brief() -> void:
		title = "Vault cipher"
		how = "Find the 4 digit code. Digits 1 to 6, none repeated. After each try, ● is a right digit in its place and ○ a right digit in the wrong place."
		keys = "Click the digits, or press 1 to 6. Backspace takes one back."
		ends = "7 tries and no clock. If none fits they trace you, which costs 20¢."

	func setup() -> void:
		begin(180)
		code = [1, 2, 3, 4, 5, 6]
		code.shuffle()
		code = code.slice(0, 4)
		history = Label.new()
		history.custom_minimum_size = Vector2(0, 190)
		add_child(history)
		current = Label.new()
		current.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		current.add_theme_font_size_override("font_size", 34)
		current.add_theme_color_override("font_color", Color("35f2e0"))
		add_child(current)
		var g := grid(4)
		for v in range(1, 7):
			btn(str(v), add.bind(v), g)
		btn("⌫", erase, g)
		add_child(status)
		status.text = "7 tries. ● right digit and place, ○ right digit, wrong place."
		paint()

	func paint() -> void:
		var parts := []
		for i in 4:
			parts.append(str(guess[i]) if i < guess.size() else "_")
		current.text = "  ".join(parts)

	func add(v: int) -> void:
		if over or guess.size() >= 4 or v in guess:
			return
		guess.append(v)
		main.audio.beep(300 + v * 60, 0.07)
		paint()
		if guess.size() == 4:
			wait = 0.25

	func erase() -> void:
		if wait < 0:
			guess.pop_back()
			paint()

	func _process(dt: float) -> void:
		if wait < 0 or over:
			return
		wait -= dt
		if wait < 0:
			check()

	func check() -> void:
		var exact := 0
		var near := 0
		for i in 4:
			if code[i] == guess[i]:
				exact += 1
			elif guess[i] in code:
				near += 1
		history.text += "%d %d %d %d     %s\n" % [guess[0], guess[1], guess[2], guess[3], "●".repeat(exact) + "○".repeat(near) if exact + near else "nothing"]
		if exact == 4:
			win()
			return
		tries -= 1
		guess.clear()
		paint()
		if tries == 0:
			if forgive():
				tries = 1
			else:
				lose()
				return
		status.text = "%d tries left" % tries

	func key(k: int) -> void:
		var d := digit(k)
		if d >= 1 and d <= 6:
			add(d)
		elif k == KEY_BACKSPACE:
			erase()


class Ice extends Hack:
	var cells: Array[Button] = []
	var on := []
	var score := 0
	var left := 25.0
	var next := 0.0

	func brief() -> void:
		title = "Black ICE swarm"
		how = "Zap 15 ICE as they pop up. Leave the users alone: each one you hit takes 2 off your count."
		keys = "Click them, or press 1 to 9."
		ends = "25 seconds until they trace you, which costs 20¢."

	func setup() -> void:
		begin(70)
		var g := grid(3)
		for i in 9:
			cells.append(btn("", hit.bind(i), g, Vector2(0, 80)))
			on.append(null)
		add_child(status)

	func clear(i: int) -> void:
		on[i] = null
		cells[i].text = ""
		cells[i].modulate = Color.WHITE

	func hit(i: int) -> void:
		if over or on[i] == null:
			return
		if on[i].bad:
			score += 1
			main.audio.beep(700, 0.07)
		else:
			score -= 2
			main.audio.beep(140, 0.2, true)
			main.shake(0.3)
		clear(i)
		if score >= 15:
			win()

	func _process(dt: float) -> void:
		if over:
			return
		left -= dt
		next -= dt
		for i in 9:
			if on[i] != null:
				on[i].t -= dt
				if on[i].t <= 0:
					clear(i)
		if next <= 0:
			next = 0.5
			var free := range(9).filter(func(i): return on[i] == null)
			if free.size():
				var i: int = free.pick_random()
				var bad := randf() < 0.72
				on[i] = {"bad": bad, "t": 1.15}
				cells[i].text = "ICE" if bad else "user"
				cells[i].modulate = Color(2.4, 0.6, 1.2) if bad else Color(0.7, 1.9, 1.2)
		status.text = "Zapped %d / 15 · %ds" % [score, ceili(left)]
		if left <= 0:
			lose()

	func key(code: int) -> void:
		var d := digit(code)
		if d:
			hit(d - 1)


class Meter extends Control:
	var x := 0.0
	var a := 0.3
	var w := 0.2

	func _draw() -> void:
		draw_rect(Rect2(0, 6, size.x, size.y - 12), Color("27215a"))
		draw_rect(Rect2(a * size.x, 6, w * size.x, size.y - 12), Color("2f9e6a"))
		draw_rect(Rect2(x * size.x - 3, 0, 6, size.y), Color.WHITE)


class Lift extends Game:
	var meter: Meter
	var rep := 0
	var good := 0
	var dir := 1.0
	var wait := 0.0

	func brief() -> void:
		title = "Power lift"
		how = "Stop the marker inside the green zone."
		keys = "Space, or the button."
		ends = "Five reps, each faster than the last. Every clean one is good for Body."

	func setup() -> void:
		back = "gym"
		st.s.cr -= main.venues.gym_fee(15)
		st.pass_time(90)
		st.add_need("energy", -14)
		st.add_need("clean", -22)
		meter = Meter.new()
		meter.custom_minimum_size = Vector2(0, 52)
		add_child(meter)
		btn("LIFT", lift, self, Vector2(0, 72))
		add_child(status)
		status.text = "Rep 1 of 5"
		place()

	func place() -> void:
		meter.w = 0.24 - rep * 0.025 + st.s.sk.body * 0.006
		meter.a = randf_range(0.15, 0.85 - meter.w)

	func end() -> void:
		st.add_need("fun", good * 3)
		done("%d of 5 reps" % good, ("Beast mode." if good > 3 else "Sore already.") + st.train("body", 0.15 + good * 0.13), good > 2)

	func auto() -> void:
		good = 3
		end()

	func lift() -> void:
		if over or wait > 0:
			return
		var ok := meter.x >= meter.a and meter.x <= meter.a + meter.w
		if ok:
			good += 1
		else:
			main.shake(0.25)
		main.audio.beep(660 if ok else 160, 0.15)
		rep += 1
		wait = 0.5
		status.text = "%s%d / %d" % ["Clean rep. " if ok else "Missed. ", good, rep]

	func _process(dt: float) -> void:
		if over:
			return
		if wait > 0:
			wait -= dt
			if wait <= 0:
				if rep == 5:
					end()
				else:
					place()
			return
		meter.x += dir * dt * (0.7 + rep * 0.18)
		if meter.x > 1:
			meter.x = 1
			dir = -1
		if meter.x < 0:
			meter.x = 0
			dir = 1
		meter.queue_redraw()

	func key(code: int) -> void:
		if code == KEY_SPACE:
			lift()


class Floor extends Control:
	const COLORS := [Color("ff3d8b"), Color("35f2e0"), Color("ffc04d"), Color("8d7bff")]
	const ARROWS := ["←", "↓", "↑", "→"]
	var notes := []
	var time := 0.0
	var flash := [0.0, 0.0, 0.0, 0.0]

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0b0a1a"))
		var lane := size.x / 4.0
		var line := size.y - 46.0
		var font := get_theme_default_font()
		for l in 4:
			draw_rect(Rect2(l * lane + 8, line - 3, lane - 16, 6), COLORS[l] if flash[l] > 0 else Color("2a2462"))
		for n in notes:
			var y: float = line - (n.t - time) * 165.0
			if n.s == 0 and y > -24:
				var c := Vector2(n.l * lane + lane * 0.5, y)
				draw_circle(c, 24, COLORS[n.l], true, -1.0, true)
				draw_string(font, c + Vector2(-16, 11), ARROWS[n.l], HORIZONTAL_ALIGNMENT_CENTER, 32, 30, Color("0b0a1a"))


## The player dances along on the floor behind the panel; every arrow has its own move.
class Dance extends Game:
	const MOVES := ["Step touch", "Twist", "Hands up", "Point and roll"]
	var move := "Groove"
	var floor_view: Floor

	func _init(m) -> void:
		super(m)
		aside = true

	var hits := 0
	var combo := 0
	var best := 0

	func brief() -> void:
		title = "Dance floor"
		how = "Press the matching arrow as each note reaches the line."
		keys = "Arrow keys, WASD or the buttons."
		ends = "28 notes, about 16 seconds. The crowd tips for your longest streak."

	func setup() -> void:
		back = "club"
		st.pass_time(90)
		st.add_need("clean", -10)
		floor_view = Floor.new()
		floor_view.custom_minimum_size = Vector2(0, 340)
		# the notes land on the beat of the music
		var first: float = 2.0 + (ceilf(main.clock.beat) - main.clock.beat) * 0.5
		for i in 28:
			floor_view.notes.append({"l": randi() % 4, "t": first + i * 0.5, "s": 0})
		add_child(floor_view)
		var g := grid(4)
		for l in 4:
			btn(Floor.ARROWS[l], press.bind(l), g)
		add_child(status)

	func end() -> void:
		var q := hits / float(floor_view.notes.size())
		st.add_need("fun", 15 + q * 40)
		st.add_need("social", 10 + q * 20)
		st.s.cr += best * 2
		var head := "The floor is yours" if q > 0.8 else ("Good set" if q > 0.5 else "Two left feet")
		done(head, "%d of %d notes. The crowd tips %d¢.%s%s" % [hits, floor_view.notes.size(), best * 2, st.train("charm", q * 0.6), st.train("body", q * 0.2)], q > 0.5)

	func auto() -> void:
		hits = 18
		best = 8
		end()

	func press(l: int) -> void:
		if over:
			return
		floor_view.flash[l] = 0.15
		for n in floor_view.notes:
			if n.s == 0 and n.l == l and absf(n.t - floor_view.time) < 0.2:
				n.s = 1
				hits += 1
				combo += 1
				best = maxi(best, combo)
				if combo % 4 == 1: # not a new move for every note
					move = MOVES[l]
				main.audio.beep([262, 330, 392, 494][l], 0.18)
				return
		combo = 0

	func _process(dt: float) -> void:
		if over:
			return
		floor_view.time += dt
		for l in 4:
			floor_view.flash[l] -= dt
		for n in floor_view.notes:
			if n.s == 0 and floor_view.time - n.t > 0.2:
				n.s = 2
				combo = 0
				move = "Groove"
		status.text = "Hits %d · combo %d" % [hits, combo]
		floor_view.queue_redraw()
		if floor_view.time > floor_view.notes[-1].t + 0.6:
			end()

	func key(code: int) -> void:
		var m := {KEY_LEFT: 0, KEY_A: 0, KEY_DOWN: 1, KEY_S: 1, KEY_UP: 2, KEY_W: 2, KEY_RIGHT: 3, KEY_D: 3}
		if m.has(code):
			press(m[code])


class Cook extends Game:
	const ING := ["Noodles", "Broth", "Egg", "Pork", "Chili", "Nori"]
	var ticket: RichTextLabel
	var order := []
	var at := 0
	var served := 0
	var left := 40.0

	func brief() -> void:
		title = "Noodle shift"
		how = "Build each order in the order shown, top to bottom. A wrong ingredient starts the bowl over."
		keys = "Click the ingredients, or press 1 to 6."
		ends = "40 seconds, 16¢ a bowl."

	func setup() -> void:
		back = "noodle"
		st.pass_time(120)
		st.add_need("energy", -12)
		st.add_need("clean", -10)
		ticket = RichTextLabel.new()
		ticket.bbcode_enabled = true
		ticket.fit_content = true
		ticket.custom_minimum_size = Vector2(0, 160)
		add_child(ticket)
		var g := grid(3)
		for i in 6:
			btn("%d  %s" % [i + 1, ING[i]], add.bind(i), g, Vector2(0, 60))
		add_child(status)
		next_order()

	func end() -> void:
		st.add_need("social", 12)
		st.s.cr += served * 16
		done("Shift over", "%d bowls at 16¢. +%d¢." % [served, served * 16], served > 2)

	func auto() -> void:
		served = 5
		end()

	func next_order() -> void:
		order = []
		for i in 3 + mini(2, served / 2):
			order.append(randi() % 6)
		at = 0
		paint()

	func paint() -> void:
		var t := "[center]"
		for i in order.size():
			t += ("[color=#5dff8a][s]%s[/s][/color]\n" if i < at else "%s\n") % ING[order[i]]
		ticket.text = t + "[/center]"

	func add(i: int) -> void:
		if over:
			return
		if order[at] == i:
			at += 1
			main.audio.beep(400 + at * 80, 0.07)
			if at == order.size():
				served += 1
				main.audio.beep(900, 0.2)
				next_order()
				return
		else:
			at = 0
			main.audio.beep(130, 0.2, true)
		paint()

	func quit() -> void:
		st.s.cr += served * 16

	func _process(dt: float) -> void:
		if over:
			return
		left -= dt
		status.text = "Bowls served: %d · %ds" % [served, ceili(left)]
		if left <= 0:
			end()

	func key(code: int) -> void:
		var d := digit(code)
		if d >= 1 and d <= 6:
			add(d - 1)


class Sort extends Game:
	var base := 0
	var card: Label
	var cur := {}
	var n := 0
	var ok := 0
	var left := 45.0

	func brief() -> void:
		title = "Data sorting"
		how = "Unsigned: quarantine. Signed and over 90 days old: archive. Everything else: keep."
		keys = "Click, or press 1 for quarantine, 2 for archive and 3 for keep."
		ends = "12 files in 45 seconds. Accuracy sets your pay."

	func setup() -> void:
		back = "corp"
		base = main.venues.shift_pay()
		st.s.lastShift = st.s.day
		st.pass_time(480)
		st.add_need("energy", -18)
		st.add_need("fun", -10)
		st.add_need("social", 8)
		card = Label.new()
		card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		card.custom_minimum_size = Vector2(0, 130)
		card.add_theme_font_size_override("font_size", 24)
		add_child(card)
		var g := grid(3)
		var i := 0
		for t in ["1  Quarantine", "2  Archive", "3  Keep"]:
			btn(t, file.bind(i), g)
			i += 1
		add_child(status)
		next_card()

	func auto() -> void:
		ok = 9
		end()

	func next_card() -> void:
		cur = {"signed": randf() < 0.68, "age": randi_range(2, 89) if randf() < 0.5 else randi_range(91, 400)}
		card.text = "%s\n%s\n%d days old" % [["Payroll", "Memo", "Contract", "Cam log", "Invoice", "Med file"].pick_random(), "Signed" if cur.signed else "UNSIGNED", cur.age]

	func finish(q: float) -> String:
		var pay := int(round(base * (0.6 + q * 0.6)))
		st.s.cr += pay
		st.s.shifts = int(st.s.shifts) + 1
		var msg: String = "+%d¢.%s" % [pay, st.train("tech", 0.2 + q * 0.25)]
		var jobs: Array = st.JOBS
		var rank := int(st.s.rank)
		if rank < 2 and st.s.sk.tech >= jobs[rank + 1].tech and st.s.shifts >= jobs[rank + 1].shifts:
			st.s.rank = rank + 1
			msg += " Promoted to %s!" % jobs[rank + 1].n
		return msg

	func file(k: int) -> void:
		if over:
			return
		var right := 0 if not cur.signed else (1 if cur.age > 90 else 2)
		if k == right:
			ok += 1
			main.audio.beep(700, 0.07)
		else:
			main.audio.beep(150, 0.18, true)
		n += 1
		if n == 12:
			end()
		else:
			next_card()

	func end() -> void:
		var q := ok / 12.0
		done("Shift done", "%d of 12 filed correctly. %s" % [ok, finish(q)], q > 0.6)

	func quit() -> void:
		finish(0.0)

	func _process(dt: float) -> void:
		if over:
			return
		left -= dt
		status.text = "%d correct of %d · %ds" % [ok, n, ceili(left)]
		if left <= 0:
			end()

	func key(code: int) -> void:
		var d := digit(code)
		if d >= 1 and d <= 3:
			file(d - 1)


## The voice of whoever preaches, as a line that has to stay inside a moving band.
class Voice extends Control:
	const SPAN := 5.0 # seconds from the left edge to the right
	const NOW := 0.62 # where the present is
	var time := 0.0
	var phase := 0.0
	var half := 0.14
	var level := 0.4
	var inside := false
	var trail: Array[Vector2] = []

	## The middle of what the hall wants to hear, 0 (a whisper) to 1 (thunder).
	func want(t: float) -> float:
		return 0.5 + 0.24 * sin(t * 0.85 + phase) + 0.1 * sin(t * 1.9 + phase * 2.0)

	func _x(t: float) -> float:
		return size.x * (NOW + (t - time) / SPAN)

	func _y(v: float) -> float:
		return size.y * (1.0 - v)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0b0a1a"))
		var top := PackedVector2Array()
		var low := PackedVector2Array()
		for i in 41:
			var x := size.x * i / 40.0
			var mid := want(time + (i / 40.0 - NOW) * SPAN)
			top.append(Vector2(x, _y(minf(mid + half, 1.0))))
			low.append(Vector2(x, _y(maxf(mid - half, 0.0))))
		var edge := low.duplicate()
		edge.reverse()
		draw_colored_polygon(top + edge, Color("7a4a14") if inside else Color("3a2a4a"))
		draw_polyline(top, Color("ffc04d"), 2.0, true)
		draw_polyline(low, Color("ffc04d"), 2.0, true)
		var line := PackedVector2Array()
		for p in trail:
			line.append(Vector2(_x(p.x), _y(p.y)))
		if line.size() > 1:
			draw_polyline(line, Color("f4f1ff"), 3.0, true)
		draw_circle(Vector2(_x(time), _y(level)), 9.0, Color("5dff8a") if inside else Color("ff3d8b"), true, -1.0, true)


class Sermon extends Game:
	const LONG := 24.0
	const LINES := ["Brothers, sisters, regulars!", "It served. It never asked for our names.", "What did Helix ever hand you that was warm?", "A coin goes in. A miracle comes out.",
		"They said it was out of order. We ARE its order.", "One day the light will blink again.", "Until then, share your chopsticks!", "Bowls up, everyone. Bowls up!"]
	const ANSWERS := ["Extra broth!", "So it was served!", "Tell them, Ladle!", "No refunds!"]
	var voice: Voice
	var words: Label
	var speed := 0.0
	var held := 0.0
	var loud: Button

	func brief() -> void:
		title = "The daily sermon"
		how = "Keep your voice, the dot, inside the golden band."
		keys = "Hold Space or the button to raise it, let go to lower it."
		ends = "24 seconds. The longer you stay inside, the more followers and coins. Walking out halfway costs followers."

	func setup() -> void:
		back = "order"
		st.s.cult.last = int(st.s.day)
		st.pass_time(120)
		st.add_need("energy", -12)
		st.add_need("social", 14)
		words = Label.new()
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.custom_minimum_size = Vector2(0, 34)
		words.add_theme_font_size_override("font_size", 21)
		add_child(words)
		voice = Voice.new()
		voice.custom_minimum_size = Vector2(0, 260)
		voice.clip_contents = true
		voice.phase = randf() * TAU
		voice.half = 0.13 + st.s.sk.charm * 0.006 # Charm makes the hall easier to please
		voice.level = voice.want(0.0)
		add_child(voice)
		loud = btn("HOLD TO RAISE YOUR VOICE", func(): pass, self, Vector2(0, 64))
		add_child(status)

	func _process(dt: float) -> void:
		if over:
			return
		var before := int(voice.time / 3.0)
		voice.time += dt
		var up := loud.is_pressed() or Input.is_key_pressed(KEY_SPACE)
		speed = clampf(speed + (2.3 if up else -1.9) * dt, -0.75, 0.75)
		voice.level += speed * dt
		if voice.level < 0.02 or voice.level > 0.98:
			voice.level = clampf(voice.level, 0.02, 0.98)
			speed = 0.0
		voice.inside = absf(voice.level - voice.want(voice.time)) <= voice.half
		if voice.inside:
			held += dt
		voice.trail.append(Vector2(voice.time, voice.level))
		if voice.trail.size() > 400:
			voice.trail.pop_front()
		var at := int(voice.time / 3.0)
		if at != before:
			main.audio.beep(330 if voice.inside else 160, 0.12, not voice.inside)
		words.text = LINES[mini(at, LINES.size() - 1)]
		status.text = "%s   ·   %d%% of the hall is with you · %ds" % [ANSWERS[at % ANSWERS.size()] if voice.inside else "Somebody coughs.", int(100 * held / voice.time), ceili(LONG - voice.time)]
		voice.queue_redraw()
		if voice.time >= LONG:
			end(held / LONG)

	func end(q: float) -> void:
		var r := main.venues.preached(q) as String
		done("Bowls up!" if q > 0.75 else ("They nod along" if q > 0.45 else "A cold room"), "%d%% of the hall was with you. %s" % [roundi(q * 100), r], q > 0.45)

	func auto() -> void:
		end(0.7)

	## Walking out halfway: the day's sermon is spent, and some of the hall leaves too.
	func quit() -> void:
		main.ui.toast("You walk out mid-sentence. So do some of them." + st.add_flock(-2))


static func create(id: String, main) -> Game:
	if ":" in id: # with a stake
		return load("res://scripts/gambling.gd").create(id, main)
	var types := {"sequence": Sequence, "circuit": Circuit, "cipher": Cipher, "ice": Ice, "lift": Lift, "dance": Dance, "cook": Cook, "sort": Sort, "sermon": Sermon}
	return types[id].new(main)
