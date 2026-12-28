extends RefCounted
## What each stat does, what raises it and what lowers it, for the tooltips on the meters and skills.
## The numbers follow state.gd, venues.gd, minigames.gd and main.gd. Change a rule there, and change its line here;
## tests/tips.gd checks the ones that can be computed.

const State = preload("res://scripts/state.gd")

## what: the effect. up and down: what moves it. low: the level below which warn applies (at or below, for 0).
const TIPS := {
	"food": {"n": "Food", "what": "How well fed you are. At 0 you pass out: a clinic takes up to 100¢, and you wake up at home without your parcel.",
		"up": "Noodles, snacks, vending machines, soup, nutrient paste.", "down": "Time. Slower while you sleep.", "low": 25, "warn": "Eat something soon."},
	"energy": {"n": "Energy", "what": "Work, training, netruns and dancing need it. Below 12 you move 40% slower. At 0 you pass out: a clinic takes up to 100¢, and you wake up at home without your parcel.",
		"up": "Sleep, naps, coffee, drinks from vending machines, stim patches.", "down": "Time awake, sprinting, work, training, netruns.", "low": 30, "warn": "Too tired for a Helix shift, which needs 30. Most other work needs 15 to 20."},
	"clean": {"n": "Hygiene", "what": "Below 25, Helix security will not let you in to work.",
		"up": "Showers, the laundromat, cleansing wipes.", "down": "Time, lifting, dancing, cooking shifts, hoops, scrap.", "low": 25, "warn": "Shower before your next Helix shift."},
	"fun": {"n": "Fun", "what": "One fifth of your mood. Below 40 mood, Helix shifts pay 30% less.",
		"up": "Dancing, shows, the arcade, flirting, evenings out, time with friends, won netruns.", "down": "Time awake, Helix shifts, night courses, nutrient paste, failed netruns.", "low": 25, "warn": "Do something you like. It is dragging your mood down."},
	"social": {"n": "Social", "what": "One fifth of your mood. Below 40 mood, Helix shifts pay 30% less.",
		"up": "Chats, evenings out, time with friends or a partner, bars, karaoke, Afterglow, sermons, a word with a member of The Last Order.", "down": "Time awake. A partner slows it by a third.", "low": 25, "warn": "Talk to somebody. It is dragging your mood down."},
	"mood": {"n": "Mood", "what": "The average of Food, Energy, Hygiene, Fun and Social. Below 40, Helix shifts pay 30% less.",
		"up": "Filling whichever meter is lowest.", "down": "Any meter that runs low.", "low": 40, "warn": "Your Helix pay is cut right now."},
	"tech": {"n": "Tech", "what": "Each level adds 8% to netrun pay. Helix promotions need Tech 4 and Tech 7. Firewalls in the Chromewire need Tech 2 to 10.",
		"up": "Night courses, won netruns, Helix shifts, helping in a workshop."},
	"body": {"n": "Body", "what": "Each level makes you move 2% faster and widens the green zone in Power lift.",
		"up": "Power lifts, parcels delivered on time, hoops, dancing."},
	"charm": {"n": "Charm", "what": "Each level adds 1 to the bond you gain from every chat. A bond of 60 makes a friend, with a perk. It also makes flirting work faster, and a sermon easier to hold.",
		"up": "Working the room at Afterglow, dancing, chats, flirting, sermons, winning people over for The Last Order."},
}
const SKILLS := ["tech", "body", "charm"]

## How much a need falls in an hour awake, asked of the rules themselves so that implants count.
static func drain(st, key: String) -> float:
	var t := State.new()
	t.s = st.s.duplicate()
	t.s.min = 0.0
	t.s[key] = 50.0
	t.pass_time(60.0)
	return 50.0 - t.s[key]

static func value(st, key: String) -> int:
	if key == "mood":
		return st.mood()
	return int(st.s.sk[key]) if key in SKILLS else int(round(st.s[key]))

## Lines of [text, kind] under the name. Kinds: "what", "now", "up", "down", "warn".
static func lines(st, key: String) -> Array:
	var t: Dictionary = TIPS[key]
	var out := [[t.what, "what"]]
	if key in SKILLS:
		var v: float = st.s.sk[key]
		if v >= 10.0:
			out.append(["As high as it goes.", "now"])
		else:
			out.append(["%d%% of the way to level %d. The highest is 10." % [int((v - floorf(v)) * 100.0 + 0.01), int(v) + 1], "now"])
	elif key != "mood":
		out.append(["Falls by %.1f an hour while you are awake." % drain(st, key), "now"])
	out.append(["Raised by: " + t.up, "up"])
	if t.has("down"):
		out.append(["Lowered by: " + t.down, "down"])
	else:
		out.append(["Skills never go down.", "down"])
	var level: float = float(st.mood()) if key == "mood" else (st.s[key] if not key in SKILLS else 100.0)
	if t.has("low") and level < t.low:
		out.append([t.warn, "warn"])
	return out


## A row that explains a stat while the mouse rests on it. The key "skills" explains all three, before a life begins.
class Row extends HBoxContainer:
	const Tips = preload("res://scripts/stat_tips.gd")
	var ui
	var key := ""

	static func make(ui_, key_: String, parent: Node) -> Row:
		var r := Row.new()
		r.ui = ui_
		r.key = key_
		r.tooltip_text = key_ # only has to be there: what is shown is made below
		r.mouse_filter = Control.MOUSE_FILTER_STOP
		r.mouse_default_cursor_shape = Control.CURSOR_HELP
		parent.add_child(r)
		return r

	func _make_custom_tooltip(_text: String) -> Object:
		var v := VBoxContainer.new()
		v.custom_minimum_size = Vector2(340, 0)
		v.add_theme_constant_override("separation", 6)
		if key == "skills":
			for k in Tips.SKILLS:
				ui._label(Tips.TIPS[k].n, 18, ui.CYAN, v, ui.bold)
				_line(v, Tips.TIPS[k].what, "what")
			return v
		var st = ui.main.st
		if st.s.is_empty():
			return null
		ui._label("%s  %d%s" % [Tips.TIPS[key].n, Tips.value(st, key), "" if key in Tips.SKILLS else "/100"], 20, ui.CYAN, v, ui.bold)
		for l in Tips.lines(st, key):
			_line(v, l[0], l[1])
		return v

	func _line(v: Node, text: String, kind: String) -> void:
		var color: Color = {"what": Color("ece9ff"), "warn": ui.AMBER}.get(kind, ui.DIM)
		var l: Label = ui._wrap(ui._label(text, 15, color, v))
		l.custom_minimum_size = Vector2(340, 0) # wrapped text needs its width before it can tell its height
