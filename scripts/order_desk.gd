extends RefCounted
## What the player can do with the named members of The Last Order: in the street, and in the four rooms behind the hall.
## The lists and the rules are in order.gd. Menus look like those in venues.gd.

const State := preload("res://scripts/state.gd")
const Order := preload("res://scripts/order.gd")
const TITLE := {"pot": "The kitchen", "board": "Dispatch", "parts": "The little Machine", "bunks": "The bunks"}

var main
var st: State
var _team: Array = [] # who is picked for the errand on the table

func _init(m, state: State) -> void:
	main = m
	st = state

func _a(label: String, info: String, run: Callable, why := "", scene := [], say := "") -> Dictionary:
	var a := {"label": label, "info": info, "run": run, "why": why}
	if scene:
		a.scene = scene
	if say:
		a.say = say
	return a

func _open(menu: Callable) -> Callable:
	return func(): main.ui.open_sheet(menu)

## The menu of one spot in the back rooms.
func spot(which: String) -> Dictionary:
	return call("_" + which)

func _bunks() -> Dictionary:
	return {"title": TITLE.bunks, "text": "Three beds and a rota. Yours is the middle one: the leader gets the one that does not squeak.", "acts": [
		main.venues._act("Power nap, 2 hours", "Some energy", 0, 120, {"energy": 25}, "Somebody has put a folded paper hat on your pillow.", "", true)]}

# ---------- in the street ----------
## Somebody who might join. Every one of them can be won over in one of three ways, and says so between the lines.
func recruit(id: String) -> Dictionary:
	var p: Dictionary = Order.PEOPLE[id]
	var title := "%s, %s" % [p.n, p.role]
	if Order.has(st.s, id):
		return {"title": title, "text": "%s has packed already, and will be in the rooms behind the hall. Good at: %s." % [p.n, _good_at(id)], "acts": []}
	var why := ""
	var room: int = Order.ROOM[st.order_rank()]
	if Order.asked_today(st.s, id):
		why = "Not today. Try again tomorrow"
	elif Order.crew(st.s).size() >= room:
		why = "No room: %d members is all a %s can look after" % [room, State.ORDER[st.order_rank()].n]
	var acts := []
	for k in Order.PITCHES:
		var o: Dictionary = Order.PITCHES[k]
		var fits: bool = p.likes == k
		acts.append(_a(o.label + ("  ·  %d¢" % o.cost if o.cost else ""), o.info, _pitch.bind(id, k), why if why else ("Not enough credits" if st.s.cr < o.cost else ""),
			["pitch", k + ("+" if fits else "")], p.yes if fits else p.no))
	return {"title": title, "text": "\"%s\"\n\nGood at: %s." % [p.hi, _good_at(id)], "acts": acts}

func _pitch(id: String, how: String) -> String:
	var p: Dictionary = Order.PEOPLE[id]
	var o: Dictionary = Order.PITCHES[how]
	st.s.cr -= o.cost
	st.pass_time(o.mins)
	st.add_need("social", 8)
	if p.likes != how:
		Order.say_no(st.s, id)
		return "%s: \"%s\"" % [p.n, p.no]
	Order.welcome(st.s, id)
	return "%s: \"%s\" %s joins The Last Order.%s%s" % [p.n, p.yes, p.n, st.add_flock(1), st.train("charm", 0.15)]

func _good_at(id: String) -> String:
	var skill: Dictionary = Order.PEOPLE[id].skill
	var keys := skill.keys()
	keys.sort_custom(func(a, b): return skill[a] > skill[b])
	return ", ".join(keys.map(func(k): return "%s %d" % [Order.SKILLS[k], skill[k] + Order.stars(st.s, id)]))

func _stars(id: String) -> String:
	var n := Order.stars(st.s, id)
	return "★".repeat(n) + "☆".repeat(Order.STARS - n)

# ---------- members ----------
func member(id: String) -> Dictionary:
	var p: Dictionary = Order.PEOPLE[id]
	var m := Order.member(st.s, id)
	if m.is_empty():
		return {"title": p.n, "text": "%s has gone home, with a paper hat to remember you by." % p.n, "acts": []}
	var sulking := Order.sulks(st.s, id)
	var left: String = "%d more to the next star" % (Order.STAR - int(m.get("xp", 0)) % Order.STAR) if Order.stars(st.s, id) < Order.STARS else "nothing left to learn"
	var drilled: bool = int(m.get("drill", 0)) == int(st.s.day)
	var talked: bool = int(m.get("talk", 0)) == int(st.s.day)
	var line: String = p.chat[int(st.s.day) % p.chat.size()]
	return {"title": "%s, %s" % [p.n, p.role], "text": "%s  %s. Practice: %s.%s" % [_stars(id), _good_at(id), left, " Sulking until tomorrow, or until somebody cooks." if sulking else ""], "acts": [
		_a("Have a word", "Some company", _word.bind(id, line), "You already did today" if talked else "", ["chat"], line),
		_a("Practise together", "1 hour, costs energy. 2 practice points", _drill.bind(id), "Once a day is enough" if drilled else ("Nothing left to learn" if Order.stars(st.s, id) >= Order.STARS else ("Too tired" if st.s.energy < 15 else "")),
			["drill", p.skill.find_key(p.skill.values().max())]),
		_a("Let %s go home" % p.n, "Makes room for somebody else", _open(_sure.bind(id)))]}

func _word(id: String, line: String) -> String:
	Order.member(st.s, id).talk = int(st.s.day)
	st.pass_time(20)
	st.add_need("social", 10)
	st.add_need("fun", 4)
	return "%s: \"%s\"" % [Order.PEOPLE[id].n, line]

func _drill(id: String) -> String:
	Order.member(st.s, id).drill = int(st.s.day)
	st.pass_time(60)
	st.add_need("energy", -8)
	st.add_need("fun", 5)
	var up := Order.practise(st.s, id, 2)
	var n: String = Order.PEOPLE[id].n
	return "%s is getting better at this. So are you." % n + (" A new star: every skill of %s goes up by 1." % n if up else "")

func _sure(id: String) -> Dictionary:
	var n: String = Order.PEOPLE[id].n
	return {"title": "Say goodbye to %s?" % n, "text": "No hard feelings. The stars are lost, but %s can be asked again another day." % n, "acts": [
		_a("Yes, with a bowl for the road", "", _farewell.bind(id)), _a("No, stay", "", _open(member.bind(id)))]}

func _farewell(id: String) -> String:
	st.s.cult.crew.erase(id)
	Order.say_no(st.s, id)
	main.scenes.part(false)
	if main.room:
		main.room.see_off([id])
	main.ui.open_sheet(member.bind(id))
	return ""

# ---------- kitchen ----------
func _pot() -> Dictionary:
	var here := Order.home(st.s)
	var low := here.filter(func(id): return Order.sulks(st.s, id))
	return {"title": TITLE.pot, "text": "The big pot has not been empty since the Machine stopped. " + ("Nobody is home to eat from it." if here.is_empty() else "%s would not say no to a bowl.%s" % [Order.names(here), " Sulking: %s." % Order.names(low) if low else ""]), "acts": [
		_a("Cook for everybody  ·  25¢", "A meal, company, and nobody sulks afterwards. 45 minutes", _cook, "Not enough credits" if st.s.cr < 25 else "", ["stir", "dipper"])]}

func _cook() -> String:
	st.s.cr -= 25
	st.pass_time(45)
	st.add_need("food", 35)
	var here := Order.home(st.s)
	st.add_need("social", mini(4 * here.size(), 16))
	for id in here:
		Order.member(st.s, id).erase("sulk")
	return "You eat straight from the ladle, as the founders did." if here.is_empty() else "Bowls up! For a while nobody says a word, and that is the best review there is."

# ---------- dispatch ----------
func _board() -> Dictionary:
	var acts := []
	var back := Order.reports(st.s)
	for i in back.size():
		acts.append(_a("Hear the report of %s" % Order.names(back[i].who), Order.ERRANDS[back[i].m].n, _hear.bind(i)))
	var out := Order.errands(st.s)
	for m in Order.ERRANDS:
		var e: Dictionary = Order.ERRANDS[m]
		if m == "part" and Order.whole(st.s):
			continue
		var why := ""
		if out.any(func(o): return o.m == m):
			why = "They are on it"
		elif st.order_rank() < e.rank:
			why = "For a %s, at %d followers" % [State.ORDER[e.rank].n, State.ORDER[e.rank].flock]
		elif Order.sent_today(st.s, m):
			why = "Once a day is enough"
		elif out.size() >= Order.AT_ONCE:
			why = "Three errands at a time is all the rail holds"
		elif Order.ready(st.s).size() < e.crew:
			why = "Needs %d member%s who %s here and not sulking" % [e.crew, "" if e.crew == 1 else "s", "is" if e.crew == 1 else "are"]
		elif st.s.cr < e.cost:
			why = "Not enough credits"
		acts.append(_a(e.n + ("  ·  %d¢" % e.cost if e.cost else ""), "%s · %d h · %d of them · brings %s" % [Order.SKILLS[e.skill], e.hours, e.crew, _reward(m)], func():
			_team = Order.best(st.s, m)
			main.ui.open_sheet(_choose.bind(m)), why))
	var text := "Order slips on a rail, and a table with the whole city on it. "
	if Order.crew(st.s).is_empty():
		text += "What is missing is somebody to send. People who might join stand about in every district: orange dots on the map."
	elif out.is_empty():
		text += "Nobody is out."
	else:
		text += "Out: " + "; ".join(out.map(func(o): return "%s (%s), back at %s" % [Order.names(o.who), Order.ERRANDS[o.m].n.to_lower(), _when(o.until)])) + "."
	return {"title": TITLE.board, "text": text, "acts": acts}

func _when(at: float) -> String:
	var t := int(at)
	return "%02d:%02d%s" % [t / 60 % 24, t % 60, "" if t / 1440 == int(st.s.day) else " tomorrow"]

func _reward(m: String) -> String:
	var e: Dictionary = Order.ERRANDS[m]
	var all := []
	if m == "part":
		all.append("a part")
	if e.pay:
		all.append("%d¢" % e.pay)
	if e.flock:
		all.append("%d follower%s" % [e.flock, "" if e.flock == 1 else "s"])
	return " and ".join(all)

## Who goes: a tick for each of them, and how likely it is to work.
func _choose(m: String) -> Dictionary:
	var e: Dictionary = Order.ERRANDS[m]
	_team = _team.filter(func(id): return id in Order.ready(st.s))
	var full: bool = _team.size() == e.crew
	var acts := [_a("Send %s" % (Order.names(_team) if _team else "nobody") + ("  ·  %d¢" % e.cost if e.cost else ""), "%d in 100 that it goes well. Back at %s" % [roundi(Order.odds(st.s, m, _team) * 100.0), _when(Order.now(st.s) + e.hours * 60.0)],
		_send.bind(m), "" if full else "Pick %d" % e.crew, ["dispatch", "note"], "Order up! %s." % Order.names(_team) if _team else "")]
	var all := Order.ready(st.s)
	all.sort_custom(func(a, b): return Order.odds(st.s, m, [a]) > Order.odds(st.s, m, [b]))
	for id in all:
		acts.append(_a(("✔ " if id in _team else "○ ") + Order.PEOPLE[id].n, "%s %d  %s" % [Order.SKILLS[e.skill], Order.PEOPLE[id].skill[e.skill] + Order.stars(st.s, id), _stars(id)], _tick.bind(id, e.crew)))
	acts.append(_a("Back to the rail", "", _open(spot.bind("board"))))
	return {"title": e.n, "text": "%s Takes %d, and %s is what counts. If it goes wrong nobody gets hurt, but they sulk for the rest of the day." % [e.what, e.crew, Order.SKILLS[e.skill].to_lower()], "acts": acts}

func _tick(id: String, most: int) -> void:
	if id in _team:
		_team.erase(id)
	else:
		if _team.size() >= most:
			_team.pop_back()
		_team.append(id)

func _send(m: String) -> void:
	Order.send(st.s, m, _team)
	st.pass_time(5)
	var who := _team
	_team = []
	if main.room:
		main.room.see_off(who)
	main.ui.open_sheet(spot.bind("board"))

func _hear(i: int) -> void:
	var r: Dictionary = st.s.cult.back[i]
	st.s.cult.back.remove_at(i)
	main.ui.open_sheet(_told.bind(settle(r)))

func _told(d: Dictionary) -> Dictionary:
	return d.merged({"acts": [_a("Back to the rail", "", _open(spot.bind("board")))]})

## Pays out a report, and says how it went.
func settle(r: Dictionary) -> Dictionary:
	var e: Dictionary = Order.ERRANDS[r.m]
	var text: String = e.good if r.good else e.bad
	var got := []
	var pay: int = e.pay if r.good else e.bad_pay
	if pay:
		st.s.cr += pay
		got.append("+%d¢" % pay)
	if r.good and r.m == "part":
		var part := Order.missing(st.s)
		if part:
			st.s.cult.get_or_add("parts", []).append(part)
			got.append("%s of the little Machine (%d of %d)" % [Order.PARTS[part], Order.parts(st.s).size(), Order.PARTS.size()])
			if main.room and main.room.has_method("add_part"):
				main.room.add_part(part)
	var title := ""
	if r.good and e.flock:
		title = st.add_flock(e.flock)
		got.append("%d new follower%s" % [e.flock, "" if e.flock == 1 else "s"])
	var up := []
	for id in r.who:
		if not Order.has(st.s, id):
			continue
		if Order.practise(st.s, id, 2 if r.good else 1):
			up.append(id)
		if not r.good:
			Order.member(st.s, id).sulk = int(st.s.day)
	text += "\n\n" + (", ".join(got) + "." if got else "Nothing in the bowl this time.") + title
	if up:
		text += " A new star for %s." % Order.names(up)
	if not r.good:
		text += " %s for the rest of the day. A warm meal would help." % ("%s sulks" % Order.names(r.who) if r.who.size() == 1 else "%s sulk" % Order.names(r.who))
	return {"title": e.n + (": it worked" if r.good else ": not quite"), "text": text}

# ---------- the little Machine ----------
func _parts() -> Dictionary:
	var have := Order.parts(st.s)
	var lines := Order.PARTS.keys().map(func(p): return ("✔ " if p in have else "○ ") + Order.PARTS[p])
	var fed: bool = int(st.s.cult.get("bowl", 0)) == int(st.s.day)
	return {"title": TITLE.parts, "text": "The big one in the hall had a little sister, for children's portions. Members can look for her parts.\n\n" + "\n".join(lines), "acts": [
		_a("Ask the little Machine for a bowl", "A free meal, once a day", _bowl, "%d of %d parts" % [have.size(), Order.PARTS.size()] if not Order.whole(st.s) else ("She is resting until tomorrow" if fed else ""), ["blessed", "bowl"])]}

func _bowl() -> String:
	st.s.cult.bowl = int(st.s.day)
	st.pass_time(20)
	st.add_need("food", 45)
	st.add_need("fun", 12)
	return "It serves. A small bowl, very hot, with a paper flag in it. Everybody pretends to have something in their eye."
