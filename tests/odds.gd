extends SceneTree
## Plays the games of the Loaded Die thousands of times: the house keeps a little of every stake but never cheats, credits add up, and
## the day ends for whoever is far enough ahead.
## godot --headless --path . --script res://tests/odds.gd
const Gambling := preload("res://scripts/gambling.gd")
const State := preload("res://scripts/state.gd")
var bad := 0

class Quiet:
	func beep(_a, _b, _c := false) -> void: pass
	func refresh() -> void: pass
	func toast(_t: String) -> void: pass

class Town:
	var font: Font = ThemeDB.fallback_font

class FakeMain:
	var st
	var audio := Quiet.new()
	var ui := Quiet.new()
	var city := Town.new()
	var ends := 0
	func finish_game(_h: String, _t: String, _g: bool, _b: String) -> void:
		ends += 1

var main := FakeMain.new()

func check(yes: bool, what: String) -> void:
	if not yes:
		bad += 1
		print("PROBLEM ", what)

func _game(what: String):
	main.st.s.cr = 10000
	for k in ["energy", "food", "fun", "social", "clean"]:
		main.st.s[k] = 90.0
	main.st.s.min = 600.0
	main.ends = 0
	var g = Gambling.create(what, main)
	g.setup()
	return g

func _init() -> void:
	seed(7)
	main.st = State.new()
	main.st.fresh("Test", "street", "Cyan", "male")
	_report("twenty-one", 0.94, 1.02, 20000, func():
		var g = _game("cards:50")
		while g.turn == "you":
			var sum: int = g.worth(g.felt.hands[1])
			var up: int = mini(g.felt.hands[0][0] % 13 + 1, 10)
			if sum in [10, 11] and g.felt.hands[1].size() == 2 and up in range(2, 10):
				g.double()
			elif sum < (17 if up == 1 or up > 6 else 13):
				g.hit()
			else:
				g.stand()
		while g.turn == "house":
			g.house()
		return g)
	_report("twenty-one unplayed", 0.88, 1.0, 6000, func(): return _auto("cards:50"))
	_report("liar's dice", 0.8, 1.05, 6000, func():
		var g = _game("liar:50")
		while g.turn != "over":
			if g.turn == "them":
				g.think()
				continue
			var best := []
			var hope := -1.0
			for n in [g.bid[0], g.bid[0] + 1]:
				for face in range(1, 7):
					if n > 0 and n <= 10 and g.higher([n, face], g.bid) and g.chance([n, face], g.tray.mine) > hope:
						hope = g.chance([n, face], g.tray.mine)
						best = [n, face]
			if g.by == "them" and (best.is_empty() or 1.0 - g.chance(g.bid, g.tray.mine, 0.27) > hope):
				g.challenge("you")
			else:
				g.want = best
				g.raise()
		return g)
	_report("liar's dice unplayed", 0.8, 1.0, 6000, func(): return _auto("liar:50"))
	_report("three cups unplayed", 0.8, 1.0, 6000, func(): return _auto("cups:50"))
	_report("three cups with perfect eyes", 5.0, 5.0, 60, func():
		var g = _game("cups:50")
		while not g.over:
			g._process(0.05)
			if g.phase == "pick":
				var place := roundi(g.crate.at[g.crate.ball])
				var all: Array = g.crate.at.map(func(x): return roundi(x))
				all.sort()
				check(all == [0, 1, 2], "two cups in one place")
				g.choose(place)
			elif g.phase == "choose":
				g.again()
		return g)
	_report("three cups blind, one round", 0.3, 0.5, 3000, func():
		var g = _game("cups:50")
		while not g.over:
			g._process(0.1)
			if g.phase == "pick":
				g.choose(randi() % 3)
			elif g.phase == "choose":
				g.cash()
		return g)
	for form in 5:
		_report("rats, form %d" % form, 0.72, 1.08, 6000, func():
			var g = _game("rats:50")
			for i in 5:
				if g.track.runners[i].form == form:
					g.choose(i)
			g._finish()
			return g)
	# the race that is shown is the race that is paid
	for n in 40:
		var g = _game("rats:10")
		g.choose(n % 5)
		var first := -1
		while not g.over:
			g._process(0.02)
			for i in 5:
				if first < 0 and g.track.runners[i].at >= 1.0:
					first = i
		check(first == g.winner, "another rat was first over the line")
		g.free()
	# leaving: a stake is gone, but not what has been decided already
	var g = _game("cards:200")
	if g.turn == "you":
		g.over = true
		g.quit()
		check(int(main.st.s.cr) == 9800, "left the table with the stake")
	g.free()
	g = _game("rats:200")
	g.choose(0)
	g.winner = 0
	g.owed = 500
	g.quit()
	check(int(main.st.s.cr) == 10300, "left before the end and was not paid")
	g.free()
	# the door for the day
	main.st.s.erase("den")
	check(main.st.ahead_today() == 0, "a life without the den")
	main.st.count_bet(300)
	main.st.count_bet(250)
	check(main.st.ahead_today() == 550, "winnings do not add up")
	main.st.s.day = int(main.st.s.day) + 1
	check(main.st.ahead_today() == 0, "yesterday still counts")
	print("ODDS OK" if bad == 0 else "ODDS FAILED: %d" % bad)
	quit(mini(bad, 1))

func _auto(what: String):
	var g = _game(what)
	g.auto()
	return g

func _report(what: String, least: float, most: float, times: int, play: Callable) -> void:
	var staked := 0.0
	var back := 0.0
	var won := 0
	for i in times:
		main.st.s.erase("den")
		var g = play.call()
		if g.owed >= 0 and not g.over: # the cards are on the table, only the pause before the pay is missing
			g.settle("", "", g.owed)
		check(main.ends == 1, what + ": ended %d times" % main.ends)
		staked += g.stake
		back += main.st.s.cr - 10000 + g.stake
		won += int(main.st.s.cr > 10000)
		check(int(main.st.s.cr) - 10000 == main.st.ahead_today(), what + ": the book is wrong")
		g.free()
	print("%s: %.1f%% won, pays back %.3f" % [what, 100.0 * won / times, back / staked])
	check(back / staked >= least and back / staked <= most, what + ": pays back too little or too much")
