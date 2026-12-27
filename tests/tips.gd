extends SceneTree
## The stat tooltips agree with the rules they describe.
## godot --headless --path . --script res://tests/tips.gd
var ok := true

class FakeMain: # the menus only bind this, nothing calls it
	func start_game(_id: String) -> void:
		pass

func check(yes: bool, what: String) -> void:
	if not yes:
		ok = false
		print("FAIL ", what)

func text(Tips, st, k: String) -> String:
	return "\n".join(Tips.lines(st, k).map(func(l): return l[0]))

func _init() -> void:
	var Tips = load("res://scripts/stat_tips.gd")
	var st = load("res://scripts/state.gd").new()
	st.fresh("Test", "street", "Cyan", "male")
	var v = load("res://scripts/venues.gd").new(FakeMain.new(), st)
	for k in st.NEEDS + ["mood"] + Tips.SKILLS:
		check(Tips.TIPS.has(k) and Tips.lines(st, k).size() >= 3, "no tooltip for " + k)
	# drain, with and without implants, and without touching the real state
	var before: String = JSON.stringify(st.s)
	check("3.8 an hour" in text(Tips, st, "food") and "3.6 an hour" in text(Tips, st, "energy"), "drain")
	check(JSON.stringify(st.s) == before, "reading a tooltip changed the state")
	st.s.ware = {"gut": true, "heart": true}
	check("2.5 an hour" in text(Tips, st, "food") and "2.3 an hour" in text(Tips, st, "energy"), "drain with implants")
	st.s.ware = {}
	# Tech: 8% a level, promotions at 4 and 7
	st.s.sk.tech = 0.0
	var base: int = v.hack_pay(1000)
	st.s.sk.tech = 1.0
	check(v.hack_pay(1000) - base == 80 and "8%" in text(Tips, st, "tech"), "netrun pay")
	check(st.JOBS[1].tech == 4 and st.JOBS[2].tech == 7, "promotions")
	# mood: 30% less below 40
	for k in st.NEEDS:
		st.s[k] = 40.0
	var full: int = v.shift_pay()
	check(not "right now" in text(Tips, st, "mood"), "mood warning too early")
	for k in st.NEEDS:
		st.s[k] = 39.0
	check(v.shift_pay() == int(round(full * 0.7)) and "right now" in text(Tips, st, "mood"), "mood pay")
	# Charm: one more bond a level
	var gain := []
	for c in [1.0, 2.0]:
		st.s.rel = {}
		st.s.sk.charm = c
		v._chat(v.NPCS[0], "")
		gain.append(st.bond("jinx"))
	check(gain[1] - gain[0] == 1.0, "charm and bond")
	# the thresholds at Helix, at a time when shifts start
	st.s.min = 600.0
	st.s.energy = 30.0
	st.s.clean = 25.0
	check(v._corp().acts[0].why == "" and Tips.lines(st, "energy").size() == 4, "Helix at the limit")
	st.s.energy = 29.0
	check(v._corp().acts[0].why != "" and Tips.lines(st, "energy").size() == 5, "Helix energy")
	st.s.energy = 30.0
	st.s.clean = 24.0
	check(v._corp().acts[0].why != "" and Tips.lines(st, "clean").size() == 5, "Helix hygiene")
	st.s.sk.body = 10.0
	check("As high" in text(Tips, st, "body"), "top level")
	print("TIPS OK" if ok else "TIPS FAILED")
	quit(0 if ok else 1)
