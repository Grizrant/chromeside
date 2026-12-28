extends RefCounted
## The games of the Loaded Die, the den in Red Light. All of it is played for the credits of the game. A stake is on the table from the
## first second, and whoever walks away leaves it there. What each game pays back on average is checked by tests/odds.gd.
const Games := preload("res://scripts/minigames.gd")

const STAKES := [10, 50, 200]
## The house shows somebody the door for the day once they are this far ahead.
const ENOUGH := 500

class Bet extends Games.Game:
	var stake := 0
	## What is coming to the player once it is decided and only has to be shown, or -1.
	var owed := -1
	## The table in the room that acts it all out (tables.gd). Without one the game is drawn in its panel.
	var table: Node3D

	func brief() -> void:
		rules()
		ends += "%sYou play for %d¢. Whoever leaves early leaves it on the table." % [" " if ends else "", stake]

	func rules() -> void:
		pass

	func setup() -> void:
		back = "bones"
		st.s.cr -= stake
		st.pass_time(15)
		st.add_need("energy", -2)
		lay()

	func lay() -> void:
		pass

	## Time to see what happened: at the table, or only a moment.
	func _show_end(pays: int, seconds: float) -> void:
		if table:
			await table.finish(pays, stake)
		elif is_inside_tree():
			await get_tree().create_timer(seconds).timeout

	## Pays out `pays`, stake included.
	func settle(head: String, text: String, pays: int) -> void:
		if over:
			return
		st.s.cr += pays
		st.count_bet(pays - stake)
		st.add_need("fun", 10 if pays > stake else (4 if pays == stake else -2))
		done(head, "%s %s" % [text, "+%d¢." % (pays - stake) if pays > stake else ("Your stake comes back." if pays == stake else "You lose %d¢." % (stake - pays))], pays >= stake)

	func quit() -> void:
		if owed >= 0:
			st.s.cr += owed
			st.count_bet(owed - stake)
			main.ui.toast("You do not wait for the end. %s" % ("%d¢ are pushed after you." % owed if owed else "It would not have helped."))
			return
		st.count_bet(-stake)
		main.ui.toast("You leave %d¢ on the table. Nobody calls you back." % stake)

	func font() -> Font:
		return main.city.font


# ---------- twenty-one ----------
class Felt extends Control:
	var hands := [[], []] # the house, the player
	var covered := true
	var font: Font
	var sums := ["", ""]

	func _draw() -> void:
		draw_style_box(_box(Color("0f3a30"), 18), Rect2(Vector2.ZERO, size))
		draw_arc(Vector2(size.x * 0.5, -size.y * 0.55), size.y * 1.12, 0.25 * PI, 0.75 * PI, 48, Color("d8b060", 0.35), 2.0, true)
		draw_string(font, Vector2(0, size.y * 0.535), "THE HOUSE STANDS ON 17", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color("d8b060", 0.7))
		for h in 2:
			var n: int = hands[h].size()
			var step := minf(78.0, (size.x - 220.0) / maxf(1.0, n))
			var y := 16.0 if h == 0 else size.y - 124.0
			for i in n:
				_card(Vector2(size.x * 0.5 - (n - 1) * step * 0.5 + i * step - 37.0, y), hands[h][i], h == 0 and i == 1 and covered)
			draw_string(font, Vector2(18, y + 62), ["HOUSE", "YOU"][h], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("a8c8b8"))
			draw_string(font, Vector2(18, y + 90), sums[h], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ffc04d"))

	static func _box(c: Color, r: int) -> StyleBoxFlat:
		var b := StyleBoxFlat.new()
		b.bg_color = c
		b.set_corner_radius_all(r)
		return b

	func _card(at: Vector2, c: int, face_down: bool) -> void:
		draw_style_box(_box(Color(0, 0, 0, 0.35), 8), Rect2(at + Vector2(2, 4), Vector2(74, 106)))
		draw_style_box(_box(Color("241a4a") if face_down else Color("f0ebdf"), 8), Rect2(at, Vector2(74, 106)))
		if face_down:
			for k in 6:
				draw_line(at + Vector2(10 + k * 11, 10), at + Vector2(10 + k * 11, 96), Color("ff3d8b", 0.55), 2.0)
			return
		var suit := c / 13
		var ink := Color("c4163a") if suit in [1, 2] else Color("1c1830")
		var word: String = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][c % 13]
		draw_string(font, at + Vector2(7, 27), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ink)
		_suit(at + Vector2(16, 42), suit, 6.5, ink)
		_suit(at + Vector2(43, 68), suit, 19.0, ink)

	func _suit(m: Vector2, suit: int, r: float, ink: Color) -> void:
		match suit:
			1: # hearts
				for s in [-1.0, 1.0]:
					draw_circle(m + Vector2(s * r * 0.45, -r * 0.3), r * 0.52, ink, true, -1.0, true)
				draw_colored_polygon(PackedVector2Array([m + Vector2(-r * 0.92, -r * 0.08), m + Vector2(r * 0.92, -r * 0.08), m + Vector2(0, r)]), ink)
			2: # diamonds
				draw_colored_polygon(PackedVector2Array([m + Vector2(0, -r), m + Vector2(r * 0.7, 0), m + Vector2(0, r), m + Vector2(-r * 0.7, 0)]), ink)
			_: # spades and clubs
				if suit == 0:
					draw_colored_polygon(PackedVector2Array([m + Vector2(-r * 0.92, r * 0.18), m + Vector2(0, -r), m + Vector2(r * 0.92, r * 0.18)]), ink)
				else:
					draw_circle(m + Vector2(0, -r * 0.5), r * 0.46, ink, true, -1.0, true)
				for s in [-1.0, 1.0]:
					draw_circle(m + Vector2(s * r * 0.45, r * 0.2), r * 0.48, ink, true, -1.0, true)
				draw_colored_polygon(PackedVector2Array([m, m + Vector2(r * 0.35, r), m + Vector2(-r * 0.35, r)]), ink)


class Cards extends Bet:
	var deck: Array = []
	var felt: Felt
	var more: Button
	var twice: Button
	var stay: Button
	var sums: Label
	var wait := 0.0 # until the house takes its next card
	var turn := "you" # you, house, over, or deal while a card is on its way

	func rules() -> void:
		title = "Twenty-one"
		how = "Get closer to 21 than the house without going over. The house stands on 17. Pictures count 10, an ace 1 or 11."
		keys = "Click, or press 1 for another card, 2 to stand and 3 to double the stake for one last card."
		ends = "A win pays the same again, an ace with a ten straight away three to two."

	func lay() -> void:
		deck = range(52)
		deck.shuffle()
		felt = Felt.new()
		felt.font = font()
		felt.custom_minimum_size = Vector2(0, 280)
		add_child(felt)
		sums = Label.new()
		sums.add_theme_font_size_override("font_size", 26)
		add_child(sums)
		felt.visible = table == null
		sums.visible = table != null
		var g := grid(3)
		more = btn("1  Another card", hit, g)
		stay = btn("2  Stand", stand, g)
		twice = btn("3  Double (%d¢ more)" % stake, double, g)
		add_child(status)
		for i in 2:
			for h in 2:
				felt.hands[h].append(deck.pop_back())
		if table:
			turn = "deal"
			status.text = "%d¢ on the table" % stake
			_buttons()
			await table.start(felt.hands, stake)
			if over:
				return
			turn = "you"
		_show()
		if worth(felt.hands[1]) == 21:
			felt.covered = false
			turn = "deal"
			_buttons()
			if table:
				await table.uncover()
				if over:
					return
			_show()
			if worth(felt.hands[0]) == 21:
				_after("Two of a kind", "Twenty-one against twenty-one.", stake)
			else:
				_after("Twenty-one!", "An ace and a ten, straight from the deck.", stake + stake * 3 / 2)

	static func worth(hand: Array) -> int:
		var sum := 0
		var aces := 0
		for c in hand:
			sum += mini(c % 13 + 1, 10)
			aces += int(c % 13 == 0)
		return sum + 10 if aces and sum <= 11 else sum

	func _show() -> void:
		felt.sums = [str(worth(felt.hands[0])) if not felt.covered else "%d + ?" % worth(felt.hands[0].slice(0, 1)), str(worth(felt.hands[1]))]
		felt.queue_redraw()
		sums.text = "You  %s        House  %s" % [felt.sums[1], felt.sums[0]]
		status.text = "%d¢ on the table" % stake
		_buttons()

	func _buttons() -> void:
		more.disabled = turn != "you"
		stay.disabled = turn != "you"
		twice.disabled = turn != "you" or st.s.cr < stake or felt.hands[1].size() > 2

	func hit() -> void:
		if over or turn != "you":
			return
		felt.hands[1].append(deck.pop_back())
		if table:
			turn = "deal"
			_buttons()
			await table.knock()
			await table.deal(1, felt.hands[1][-1], felt.hands[1].size())
			if over:
				return
			turn = "you"
		else:
			main.audio.beep(520, 0.05)
		_show()
		if worth(felt.hands[1]) > 21:
			_after("Too many", "%d. The dealer does not even smile." % worth(felt.hands[1]), 0)
		elif worth(felt.hands[1]) == 21:
			stand()

	func double() -> void:
		if over or turn != "you" or twice.disabled:
			return
		st.s.cr -= stake
		stake *= 2
		main.ui.refresh()
		if table:
			turn = "deal"
			_buttons()
			await table.more(stake / 2)
			if over:
				return
			turn = "you"
		await hit()
		if turn == "you":
			stand()

	func stand() -> void:
		if over or turn != "you":
			return
		if table:
			turn = "deal"
			_buttons()
			await table.reveal()
			if over:
				return
		turn = "house"
		felt.covered = false
		wait = 0.7
		_show()

	func _process(dt: float) -> void:
		if turn != "house" or over:
			return
		wait -= dt
		if wait > 0.0:
			return
		wait = 0.7
		house()

	func house() -> void:
		var h := worth(felt.hands[0])
		if h < 17:
			felt.hands[0].append(deck.pop_back())
			if table:
				turn = "deal"
				await table.deal(0, felt.hands[0][-1], felt.hands[0].size())
				if over:
					return
				turn = "house"
			else:
				main.audio.beep(420, 0.05)
			_show()
			return
		var y := worth(felt.hands[1])
		if h > 21:
			_after("The house is over", "It has %d, and you still have %d." % [h, y], stake * 2)
		elif y > h:
			_after("You win", "%d against %d." % [y, h], stake * 2)
		elif y == h:
			_after("Nobody wins", "%d against %d." % [y, h], stake)
		else:
			_after("The house wins", "%d against %d. It does that." % [h, y], 0)

	## Leaves the last card in sight for a moment.
	func _after(head: String, text: String, pays: int) -> void:
		turn = "over"
		owed = pays
		status.text = "%s  %s" % [head + ".", text]
		_buttons()
		await _show_end(pays, 1.3)
		if not over: # they may have left meanwhile
			settle(head, text, pays)

	## Without playing: cards up to 17, like the house.
	func auto() -> void:
		while turn == "you":
			if worth(felt.hands[1]) < 17:
				hit()
			else:
				stand()
		while turn == "house":
			house()

	func key(code: int) -> void:
		match digit(code):
			1: hit()
			2: stand()
			3: double()


# ---------- liar's dice ----------
class Tray extends Control:
	var mine: Array = []
	var theirs: Array = []
	var open := false
	var shine := 0 # the face the last bid was about, once the cups are up
	var font: Font

	func _draw() -> void:
		draw_style_box(Felt._box(Color("3a1420"), 18), Rect2(Vector2.ZERO, size))
		for row in 2:
			var y := 24.0 if row == 0 else size.y - 88.0
			draw_string(font, Vector2(18, y + 38), ["TWINS", "YOU"][row], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("e0a8b0"))
			var dice: Array = theirs if row == 0 else mine
			for i in dice.size():
				_die(Vector2(size.x * 0.5 - 180.0 + i * 78.0, y), dice[i] if row == 1 or open else 0)

	func _die(at: Vector2, n: int) -> void:
		var lit := open and n == shine
		draw_style_box(Felt._box(Color(0, 0, 0, 0.35), 12), Rect2(at + Vector2(2, 5), Vector2(62, 62)))
		draw_style_box(Felt._box(Color("5a2434") if n == 0 else (Color("ffc04d") if lit else Color("f0ebdf")), 12), Rect2(at, Vector2(62, 62)))
		if n == 0:
			draw_string(font, at + Vector2(0, 43), "?", HORIZONTAL_ALIGNMENT_CENTER, 62, 32, Color("c07a8a"))
			return
		var m := at + Vector2(31, 31)
		for p in {1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, 1], [-1, 1], [1, -1]], 5: [[-1, -1], [1, 1], [-1, 1], [1, -1], [0, 0]],
				6: [[-1, -1], [1, 1], [-1, 1], [1, -1], [-1, 0], [1, 0]]}[n]:
			draw_circle(m + Vector2(p[0], p[1]) * 16.0, 5.6, Color("241420"), true, -1.0, true)


class Liar extends Bet:
	const PAYS := 1.9
	var tray: Tray
	var bid := [0, 0] # how many, of which face
	var by := ""
	var want := [1, 2]
	var say: Button
	var call_: Button
	var turn := "you"
	var wait := 0.0
	var knobs: Label

	func rules() -> void:
		title = "Liar's dice"
		how = "Five dice each, and you see only your own. Take turns saying how many of one face lie under both cups. Each bid must be higher. If you do not believe one, call it."
		keys = "Click, or press 1 to 4 to set your bid, Space to say it and L to call them a liar."
		ends = "A win pays %s times the stake." % PAYS

	func lay() -> void:
		tray = Tray.new()
		tray.font = font()
		tray.custom_minimum_size = Vector2(0, 200)
		for i in 5:
			tray.mine.append(randi_range(1, 6))
			tray.theirs.append(randi_range(1, 6))
		tray.mine.sort()
		add_child(tray)
		tray.visible = table == null
		add_child(status)
		knobs = Label.new()
		knobs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		knobs.add_theme_font_size_override("font_size", 22)
		add_child(knobs)
		var g := grid(4)
		btn("1  Fewer", _turn.bind(0, -1), g)
		btn("2  More", _turn.bind(0, 1), g)
		btn("3  Lower face", _turn.bind(1, -1), g)
		btn("4  Higher face", _turn.bind(1, 1), g)
		var h := grid(2)
		say = btn("Space  Say it", raise, h)
		call_ = btn("L  \"Liar!\"", challenge.bind("you"), h)
		if table:
			turn = "deal"
			status.text = "%d¢ on the table." % stake
			_knobs()
			for i in 5:
				table.dice[0][i].set_meta("n", tray.theirs[i])
				table.dice[1][i].set_meta("n", tray.mine[i])
			await table.start(tray.theirs, tray.mine, stake)
			if over:
				return
			turn = "you"
		if randf() < 0.5:
			turn = "them"
			wait = 0.8
		status.text = "%d¢ on the table. %s" % [stake, "You begin." if turn == "you" else "The twins begin."]
		_knobs()

	static func higher(a: Array, b: Array) -> bool:
		return a[0] > b[0] or a[0] == b[0] and a[1] > b[1]

	func _turn(which: int, by_: int) -> void:
		if over or turn == "over":
			return
		want[which] = clampi(want[which] + by_, 1, 10 if which == 0 else 6)
		main.audio.beep(600 + 40 * want[which], 0.03)
		_knobs()

	func _knobs() -> void:
		knobs.text = "Your bid: at least %s" % _words(want)
		say.disabled = turn != "you" or not higher(want, bid)
		call_.disabled = turn != "you" or by != "them"

	static func _words(b: Array) -> String:
		return "%s %s" % [["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"][b[0]], ["", "one", "two", "three", "four", "five", "six"][b[1]] + ("" if b[0] == 1 else ("es" if b[1] == 6 else "s"))]

	func raise() -> void:
		if over or turn != "you" or not higher(want, bid):
			return
		bid = want.duplicate()
		by = "you"
		turn = "them"
		wait = 1.0
		main.audio.beep(520, 0.06)
		status.text = "You say: at least %s. The twins look at each other." % _words(bid)
		if table:
			wait = 1.6
			table.bid(true)
		_knobs()

	func _process(dt: float) -> void:
		if turn != "them" or over:
			return
		wait -= dt
		if wait <= 0.0:
			think()

	## The chance that a bid is true for somebody who sees `own`. Whoever has just named a face probably has some of it.
	static func chance(b: Array, own: Array, p := 1.0 / 6.0) -> float:
		var need: int = b[0] - own.count(b[1])
		if need <= 0:
			return 1.0
		var sum := 0.0
		for k in range(need, 6):
			var ways := 1.0
			for i in k:
				ways = ways * (5 - i) / (i + 1)
			sum += ways * pow(p, k) * pow(1.0 - p, 5 - k)
		return sum

	func think() -> void:
		var best := []
		var hope := -1.0
		for face in range(1, 7):
			var b := [bid[0] if face > bid[1] and bid[0] > 0 else bid[0] + 1, face]
			var c := chance(b, tray.theirs) + randf() * 0.1
			if c > hope:
				hope = c
				best = b
		if by == "you" and (best[0] > 10 or 1.0 - chance(bid, tray.theirs, 0.27) + randf_range(-0.1, 0.1) > hope): # now and then they let a lie pass
			challenge("them")
			return
		bid = best
		by = "them"
		turn = "you"
		want = [bid[0], bid[1] + 1] if bid[1] < 6 else [mini(bid[0] + 1, 10), 1]
		main.audio.beep(340, 0.08)
		status.text = "The twins say: at least %s." % _words(bid)
		if table:
			table.bid(false)
		_knobs()

	func challenge(who: String) -> void:
		if over or turn == "over" or by == "" or by == who:
			return
		turn = "over"
		tray.open = true
		tray.shine = bid[1]
		tray.queue_redraw()
		_knobs()
		var there: int = tray.mine.count(bid[1]) + tray.theirs.count(bid[1])
		var honest: bool = there >= bid[0]
		var won := honest == (by == "you")
		var text := "%s called %s. There %s %s." % ["You" if who == "you" else "The twins", _words(bid), "is" if there == 1 else "are", _words([there, bid[1]])]
		owed = int(stake * PAYS) if won else 0
		if table:
			status.text = "%s: \"Liar!\"" % ("You" if who == "you" else "The twins")
			await table.call_out(who == "you", bid[1])
			if over:
				return
		status.text = text
		await _show_end(owed, 2.4)
		if not over:
			settle("They pay" if won else "Caught out", text, int(stake * PAYS) if won else 0)

	## Without playing: about even, as between people who both know the game.
	func auto() -> void:
		turn = "over"
		var won := randf() < 0.47
		settle("They pay" if won else "Caught out", "You read them well." if won else "They read you better.", int(stake * PAYS) if won else 0)

	func key(code: int) -> void:
		var d := digit(code)
		if d >= 1 and d <= 4:
			_turn((d - 1) / 2, 1 if d % 2 == 0 else -1)
		elif code == KEY_SPACE:
			raise()
		elif code == KEY_L:
			challenge("you")


# ---------- three cups ----------
class Crate extends Control:
	var at := [0.0, 1.0, 2.0] # where each cup stands, 0 to 2
	var ahead := [0.0, 0.0, 0.0] # above 0 it passes in front, below 0 behind
	var up := [0.0, 0.0, 0.0] # how far each is lifted
	var ball := 1 # under which one
	var pick := -1

	func _spot(i: int) -> Vector2:
		return Vector2(size.x * (0.22 + 0.28 * at[i]), size.y * 0.72 + ahead[i] * 26.0)

	func _draw() -> void:
		draw_style_box(Felt._box(Color("4a321e"), 12), Rect2(Vector2.ZERO, size))
		for k in 5:
			draw_line(Vector2(0, size.y * (k + 0.5) / 5.0), Vector2(size.x, size.y * (k + 0.5) / 5.0), Color("2c1c10"), 3.0)
		var order := [0, 1, 2]
		order.sort_custom(func(a, b): return ahead[a] < ahead[b])
		for i in order:
			var p := _spot(i)
			draw_circle(p + Vector2(0, 6), 44.0, Color(0, 0, 0, 0.3), true, -1.0, true)
			if i == ball and up[i] > 0.02:
				draw_circle(p + Vector2(0, -8), 17.0, Color("ff3d4a"), true, -1.0, true)
				draw_circle(p + Vector2(-5, -14), 5.0, Color("ffb0b0"), true, -1.0, true)
			var q := p - Vector2(0, up[i] * 74.0)
			var wide: float = 1.0 + ahead[i] * 0.08
			draw_colored_polygon(PackedVector2Array([q + Vector2(-46, 4) * wide, q + Vector2(46, 4) * wide, q + Vector2(32, -92) * wide, q + Vector2(-32, -92) * wide]), Color("b8c0cc") if i != pick else Color("ffd080"))
			draw_colored_polygon(PackedVector2Array([q + Vector2(-46, 4) * wide, q + Vector2(-26, 4) * wide, q + Vector2(-18, -92) * wide, q + Vector2(-32, -92) * wide]), Color(1, 1, 1, 0.25))
			draw_colored_polygon(PackedVector2Array([q + Vector2(24, 4) * wide, q + Vector2(46, 4) * wide, q + Vector2(32, -92) * wide, q + Vector2(17, -92) * wide]), Color(0, 0, 0, 0.22))
			draw_rect(Rect2(q + Vector2(-50, -2) * wide, Vector2(100, 9) * wide), Color("8a929e"))


class Cups extends Bet:
	const LADDER := [1.2, 1.5, 2.0, 3.0, 5.0]
	var crate: Crate
	var round_ := 0
	var phase := "show" # show, mix, pick, reveal, choose
	var t := 0.0
	var swaps := 0
	var pair := [0, 1]
	var from := [0.0, 0.0]
	var way := 1.0
	var picks: Array[Button] = []
	var take: Button
	var on: Button

	func rules() -> void:
		title = "Three cups"
		how = "Watch the cup with the ball. Every time you find it the pile grows and the hands get faster. Take the money, or go again. One wrong cup and it is all gone."
		keys = "Click a cup, or press 1 to 3. Then T takes the money and Space goes again."
		ends = "Five rounds, up to %d times the stake." % LADDER[-1]

	func lay() -> void:
		crate = Crate.new()
		crate.custom_minimum_size = Vector2(0, 230)
		crate.ball = randi() % 3
		add_child(crate)
		crate.visible = table == null
		if table:
			table.start(stake)
		add_child(status)
		var g := grid(3)
		for i in 3:
			picks.append(btn("%d  %s" % [i + 1, ["Left", "Middle", "Right"][i]], choose.bind(i), g))
		var h := grid(2)
		take = btn("T  Take the money", cash, h)
		on = btn("Space  Go again", again, h)
		_begin()

	func pile(n: int) -> int:
		return int(stake * LADDER[n - 1]) if n > 0 else stake

	func _begin() -> void:
		phase = "show"
		owed = -1
		t = 0.0
		crate.pick = -1
		_buttons()
		status.text = "Round %d of %d, for %d¢. There it is. Keep your eyes on it." % [round_ + 1, LADDER.size(), pile(round_ + 1)]

	func _buttons() -> void:
		for b in picks:
			b.disabled = phase != "pick"
		take.disabled = phase != "choose"
		on.disabled = phase != "choose"

	func _process(dt: float) -> void:
		if over:
			return
		t += dt
		match phase:
			"show":
				crate.up[crate.ball] = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.9, 1.2, t))
				if t > 1.4:
					swaps = 5 + round_ * 2
					phase = "mix"
					_swap()
			"mix":
				var long: float = [0.5, 0.4, 0.31, 0.24, 0.19][round_]
				var u := smoothstep(0.0, 1.0, minf(t / long, 1.0))
				for k in 2:
					crate.at[pair[k]] = lerpf(from[k], from[1 - k], u)
					crate.ahead[pair[k]] = sin(u * PI) * way * (1.0 if k == 0 else -1.0)
				if t >= long:
					swaps -= 1
					if swaps > 0:
						_swap()
					else:
						phase = "pick"
						status.text = "Which one? Keys 1, 2 and 3 work too."
						_buttons()
			"reveal":
				crate.up[crate.pick] = smoothstep(0.0, 0.35, t)
				if t > 0.6:
					crate.up[crate.ball] = maxf(crate.up[crate.ball], smoothstep(0.6, 0.9, t))
				if t > 1.5:
					_judge()
		crate.queue_redraw()
		if table:
			table.sync(crate.at, crate.ahead, crate.up, crate.ball, _held())

	## The cups under the hands of the man behind the crate.
	func _held() -> Array:
		match phase:
			"show":
				return [crate.ball]
			"mix":
				return pair
			"reveal":
				return [crate.pick if t < 0.6 else crate.ball] if t > 0.05 else []
		return []

	func _swap() -> void:
		t = 0.0
		var a := randi() % 3
		pair = [a, (a + 1 + randi() % 2) % 3]
		from = [roundf(crate.at[pair[0]]), roundf(crate.at[pair[1]])]
		way = 1.0 if randf() < 0.5 else -1.0
		main.audio.beep(260 + 30 * round_, 0.03)

	func choose(place: int) -> void:
		if over or phase != "pick":
			return
		for i in 3:
			if roundi(crate.at[i]) == place:
				crate.pick = i
		phase = "reveal"
		t = 0.0
		owed = pile(round_ + 1) if crate.pick == crate.ball else 0
		_buttons()
		if table:
			table.point(place)
			t = -0.5 # the finger first, then the cup

	func _judge() -> void:
		if crate.pick != crate.ball:
			phase = "over"
			status.text = "Nothing under it but a ring of dust."
			await _show_end(0, 0.0)
			if over:
				return
			settle("Empty", "Nothing under it but a ring of dust.", 0)
			return
		round_ += 1
		main.audio.beep(760 + 60 * round_, 0.12)
		if round_ == LADDER.size():
			phase = "over"
			await _show_end(pile(round_), 0.0)
			if over:
				return
			settle("Five out of five", "He folds up the crate and says he has to see a man about a boat.", pile(round_))
			return
		phase = "choose"
		if table:
			table.grow(round_ + 1)
		_buttons()
		crate.up = [0.0, 0.0, 0.0]
		status.text = "Found it. %d¢ are yours. The next round is for %d¢, and it is faster." % [pile(round_), pile(round_ + 1)]

	func cash() -> void:
		if over or phase != "choose":
			return
		owed = pile(round_)
		phase = "over"
		_buttons()
		await _show_end(owed, 0.0)
		if over:
			return
		settle("Quick eyes", "You found it %s." % ["once", "twice", "three times", "four times"][round_ - 1], pile(round_))

	func again() -> void:
		if not over and phase == "choose":
			_begin()

	## Without playing: two rounds, found three times out of five.
	func auto() -> void:
		var won := randf() < 0.6
		settle("Quick eyes" if won else "Empty", "You found it twice." if won else "Nothing under it but a ring of dust.", pile(2) if won else 0)

	func key(code: int) -> void:
		var d := digit(code)
		if d >= 1 and d <= 3:
			choose(d - 1)
		elif code == KEY_SPACE:
			again()
		elif code == KEY_T:
			cash()


# ---------- the rats ----------
class Track extends Control:
	var runners: Array = []
	var font: Font
	var t := 0.0
	var chosen := -1

	func _draw() -> void:
		draw_style_box(Felt._box(Color("1c1a24"), 12), Rect2(Vector2.ZERO, size))
		var lane := size.y / runners.size()
		var x0 := 120.0
		var x1 := size.x - 64.0
		for k in 10: # the line at the end
			draw_rect(Rect2(x1 + (k % 2) * 8, k * size.y / 10.0, 8, size.y / 10.0), Color("f0ebdf"))
		for i in runners.size():
			var r: Dictionary = runners[i]
			var y := lane * (i + 0.5)
			if i == chosen:
				draw_rect(Rect2(0, lane * i + 2, size.x, lane - 4), Color("ffc04d", 0.13))
			draw_line(Vector2(0, lane * (i + 1)), Vector2(size.x, lane * (i + 1)), Color("3a3648"), 2.0)
			draw_string(font, Vector2(12, y + 6), r.n, HORIZONTAL_ALIGNMENT_LEFT, 108, 15, Color(r.c).lightened(0.3))
			var hop: float = absf(sin(t * 16.0 + i)) * 4.0 if r.at < 1.0 and t > 0.0 else 0.0
			var p := Vector2(lerpf(x0, x1, r.at), y - hop)
			var body := Color(r.c)
			var tail := PackedVector2Array()
			for k in 8:
				tail.append(p + Vector2(-20 - k * 4.0, 5 + sin(t * 14.0 + k * 0.8 + i) * 0.6 * k))
			draw_polyline(tail, body.darkened(0.25), 2.5, true)
			for s in [[-11.0, 0.0], [9.0, PI]]: # legs
				var swing := sin(t * 32.0 + i + s[1]) * 6.0 if hop > 0.0 else 0.0
				draw_line(p + Vector2(s[0], 6), p + Vector2(s[0] + swing, 14 + hop), body.darkened(0.3), 3.5, true)
			draw_set_transform(p, 0.0, Vector2(1.0, 0.52))
			draw_circle(Vector2.ZERO, 21.0, body, true, -1.0, true)
			draw_set_transform(p + Vector2(21, -3), 0.0, Vector2(1.0, 0.7))
			draw_circle(Vector2.ZERO, 11.0, body.lightened(0.08), true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
			draw_circle(p + Vector2(15, -11), 5.0, body.lightened(0.25), true, -1.0, true)
			draw_circle(p + Vector2(25, -5), 2.2, Color("60f0ff"), true, -1.0, true)


class Rats extends Bet:
	const NAMES := ["Colonel", "Duchess", "Fuse", "Mr. Lint", "Overdraft", "Beans", "Static", "Aunt May", "Rent", "Gravy"]
	const COLOURS := ["b0a89c", "c87a5a", "7a8ac0", "8ab07a", "c090b8"]
	## How often each lane's rat wins, and what a win pays, stake included.
	const FORM := [[0.36, 2.5], [0.25, 3.6], [0.18, 5.0], [0.13, 7.0], [0.08, 11.0]]
	var track: Track
	var t := -1.0
	var winner := 0
	var told := false
	var bets: Array[Button] = []

	func rules() -> void:
		title = "The rats"
		how = "Five rats, %s. The number behind a name is what a win pays for every credit." % ("twice round the ring, and a biscuit behind the line" if table else "one tunnel, and a biscuit at the far end")
		keys = "Click a rat, or press 1 to 5."
		ends = ""

	func lay() -> void:
		var names := NAMES.duplicate()
		names.shuffle()
		var form := range(5)
		form.shuffle()
		track = Track.new()
		track.font = font()
		track.custom_minimum_size = Vector2(0, 270)
		for i in 5:
			track.runners.append({"n": names[i], "c": COLOURS[i], "at": 0.0, "form": form[i], "wave": randf() * TAU, "ends": 0.0})
		add_child(track)
		track.visible = table == null
		if table:
			table.start(track.runners)
		var g := grid(5)
		for i in 5:
			bets.append(btn("%d  %s\nx %s" % [i + 1, names[i], str(FORM[form[i]][1]).trim_suffix(".0")], choose.bind(i), g, Vector2(0, 64)))
		for i in 5:
			bets[i].add_theme_color_override("font_color", Color(COLOURS[i]).lightened(0.35))
		add_child(status)
		status.text = "%d¢ on the table. Who is it going to be?" % stake

	func choose(i: int) -> void:
		if over or track.chosen >= 0:
			return
		track.chosen = i
		for b in bets:
			b.disabled = true
		winner = _draw_winner()
		owed = int(stake * FORM[track.runners[i].form][1]) if winner == i else 0
		for k in 5: # the seconds each needs; the winner's is the shortest
			track.runners[k].ends = 6.6 if k == winner else 6.85 + randf() * 1.3 + FORM[track.runners[k].form][1] * 0.04
		status.text = "And they are off! Your money is on %s." % track.runners[i].n
		t = 0.0
		if table:
			table.choose(i, stake)
		main.audio.beep(900, 0.2)

	func _draw_winner() -> int:
		var dice := randf()
		for k in 5:
			dice -= FORM[k][0]
			if dice < 0.0:
				for i in 5:
					if track.runners[i].form == k:
						return i
		return 0

	func _process(dt: float) -> void:
		if over or t < 0.0:
			if table and not over:
				table.wait()
			return
		var before := int(t * 5.0)
		t += dt
		track.t = t
		if int(t * 5.0) != before:
			main.audio.beep(180 + 20 * (before % 3), 0.02)
		for r in track.runners: # each has its own idea of when to hurry, and all of them arrive when they should
			var u := minf(t / r.ends, 1.0)
			r.at = clampf(u + 0.075 * sin(u * TAU * 1.5 + r.wave) * sin(u * PI), 0.0, 1.0)
		track.queue_redraw()
		if table:
			table.sync(track.runners, dt)
			if before / 5.0 < 6.6 and t >= 6.6 and not told:
				told = true
				table.finish(winner, owed > 0)
				status.text = "%s is first over the line!" % track.runners[winner].n
		if t > (9.2 if table else 7.7):
			_finish()

	func _finish() -> void:
		var r: Dictionary = track.runners[winner]
		if owed > 0:
			settle("%s wins!" % r.n, "By a whisker, and it already has the biscuit.", owed)
		else:
			settle("%s wins" % r.n, "%s stopped to wash." % track.runners[track.chosen].n, 0)

	## Without playing: the favourite.
	func auto() -> void:
		for i in 5:
			if track.runners[i].form == 0:
				choose(i)
		_finish()

	func key(code: int) -> void:
		var d := digit(code)
		if d >= 1 and d <= 5:
			choose(d - 1)


## what: the game and the stake, such as cards:50
static func create(what: String, main) -> Bet:
	var g: Bet = {"cards": Cards, "liar": Liar, "cups": Cups, "rats": Rats}[what.get_slice(":", 0)].new(main)
	g.stake = int(what.get_slice(":", 1))
	if "scenes" in main and main.st.games_on() and main.scenes.stage.get("table", "") == what.get_slice(":", 0) and main.room:
		g.table = main.room.join_table(what.get_slice(":", 0), main)
		g.aside = true
	return g
