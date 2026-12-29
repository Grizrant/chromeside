extends RefCounted
## The small parts the menus and the display are made of: drawn icons, key caps, menu entries, switches and lists.
## Everything here is drawn or built from the colours below, so no letter depends on a font the computer may not have.

const INK := Color("0b0a1a")
const PANEL := Color(0.043, 0.037, 0.098, 0.93)
const ROW := Color("17133a")
const ROW_HOVER := Color("221c54")
const LINE := Color("322b60")
const TEXT := Color("ece9ff")
const DIM := Color("a49fd0")
const FAINT := Color("6f6a98")
const CYAN := Color("35f2e0")
const PINK := Color("ff3d8b")
const AMBER := Color("ffc04d")
const TRACK := Color("27215a")


static func box(bg: Color, border: Color, radius := 8, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s

static func text(words: String, size: int, color: Color, parent: Node = null, wrap := false) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if parent:
		parent.add_child(l)
	return l

static func bar(color: Color, thick := 6) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.custom_minimum_size = Vector2(0, thick)
	for part in [["background", TRACK], ["fill", color]]:
		var s := box(part[1], Color.TRANSPARENT, thick / 2, 0)
		s.set_border_width_all(0)
		p.add_theme_stylebox_override(part[0], s)
	return p


## A line in the colours of the logo, fading out: under the title of every menu.
class Neon extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(0, 2)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var stops := [[0.0, Color("ff3d8b")], [0.35, Color("ff9a5a")], [0.7, Color("35f2e0")], [1.0, Color("35f2e0", 0.0)]]
		for i in 3:
			var a: float = stops[i][0] * size.x
			var b: float = stops[i + 1][0] * size.x
			draw_polygon(PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, size.y), Vector2(a, size.y)]),
				PackedColorArray([stops[i][1], stops[i + 1][1], stops[i + 1][1], stops[i][1]]))


## A small drawn sign.
class Icon extends Control:
	var kind := ""
	var color := DIM:
		set(v):
			if v != color:
				color = v
				queue_redraw()

	static func make(kind_: String, side: float, color_: Color, parent: Node) -> Icon:
		var i := Icon.new()
		i.kind = kind_
		i.color = color_
		i.custom_minimum_size = Vector2(side, side)
		i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		i.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(i)
		return i

	func _draw() -> void:
		var s := minf(size.x, size.y)
		var o := (size - Vector2(s, s)) * 0.5
		var at := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
		var w := maxf(1.5, s * 0.11)
		match kind:
			"food": # a bowl and its steam
				var bowl := PackedVector2Array()
				for k in 13:
					var a := PI * k / 12.0
					bowl.append(at.call(0.5 + cos(a) * 0.44, 0.5 + sin(a) * 0.4))
				draw_colored_polygon(bowl, color)
				for x in [0.35, 0.62]:
					draw_line(at.call(x, 0.12), at.call(x, 0.36), color, w, true)
			"energy":
				draw_colored_polygon(PackedVector2Array([at.call(0.6, 0.02), at.call(0.16, 0.56), at.call(0.46, 0.56), at.call(0.36, 0.98), at.call(0.84, 0.4), at.call(0.53, 0.4)]), color)
			"clean": # a drop
				var drop := PackedVector2Array([at.call(0.5, 0.02)])
				for k in 15:
					var a := -0.45 + (PI + 0.9) * k / 14.0
					drop.append(at.call(0.5 + cos(a) * 0.33, 0.62 + sin(a) * 0.33))
				draw_colored_polygon(drop, color)
			"fun": # a note
				draw_circle(at.call(0.3, 0.78), s * 0.19, color, true, -1.0, true)
				draw_line(at.call(0.45, 0.78), at.call(0.45, 0.08), color, w, true)
				draw_line(at.call(0.45, 0.12), at.call(0.82, 0.3), color, w * 1.6, true)
			"social": # two people
				for p in [[0.32, 0.3, 0.17], [0.72, 0.36, 0.14]]:
					draw_circle(at.call(p[0], p[1]), s * p[2], color, true, -1.0, true)
					var body := PackedVector2Array()
					for k in 11:
						var a := PI + PI * k / 10.0
						body.append(at.call(p[0] + cos(a) * p[2] * 1.6, 0.92 + sin(a) * p[2] * 2.0))
					draw_colored_polygon(body, color)
			"tick":
				draw_polyline(PackedVector2Array([at.call(0.12, 0.54), at.call(0.4, 0.8), at.call(0.9, 0.2)]), color, w * 1.3, true)
			"open": # not done yet
				draw_arc(at.call(0.5, 0.5), s * 0.32, 0, TAU, 24, color, w * 0.8, true)
			"parcel":
				draw_rect(Rect2(at.call(0.1, 0.22), Vector2(0.8, 0.64) * s), color, false, w)
				draw_line(at.call(0.1, 0.44), at.call(0.9, 0.44), color, w * 0.8)
				draw_line(at.call(0.5, 0.22), at.call(0.5, 0.44), color, w * 0.8)


## The name of a key, drawn like the key.
class KeyCap extends PanelContainer:
	const Parts = preload("res://scripts/widgets.gd")
	var label: Label

	static func make(words: String, parent: Node, size := 13) -> KeyCap:
		var k := KeyCap.new()
		var s := Parts.box(Color("0f0c26"), Color("544a96"), 5, 0)
		s.border_width_bottom = 3
		s.content_margin_left = 7
		s.content_margin_right = 7
		s.content_margin_top = 1
		s.content_margin_bottom = 3
		k.add_theme_stylebox_override("panel", s)
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		k.custom_minimum_size.x = size + 13
		k.label = Parts.text(words, size, TEXT, k)
		k.label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		parent.add_child(k)
		return k


class Switch extends Control:
	const Parts = preload("res://scripts/widgets.gd")
	var on := false

	func _init() -> void:
		custom_minimum_size = Vector2(42, 22)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := Parts.box(Color("12807a") if on else TRACK, CYAN if on else Color("544a96"), 11, 0)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		draw_circle(Vector2(size.x - 11 if on else 11.0, 11), 6.5, Color.WHITE if on else DIM, true, -1.0, true)


## One entry of a menu: what it is, a line about it, and on the right what it costs, a tick, a switch or a colour.
## The button keeps the whole text for the log, the tests and screen readers, but shows the labels on top of it instead.
class Entry extends Button:
	const Parts = preload("res://scripts/widgets.gd")
	var _in: MarginContainer

	static func make(a: Dictionary, bold: Font) -> Entry:
		var b := Entry.new()
		var why: String = a.why
		b.text = a.label if a.has("on") else "%s\n%s" % [a.label, why if why else a.info]
		b.disabled = why != ""
		b._build(a, bold)
		return b

	func _build(a: Dictionary, bold: Font) -> void:
		clip_text = true
		add_theme_font_size_override("font_size", 1)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
			add_theme_color_override(c, Color.TRANSPARENT)
		var name_: String = a.get("name", a.label)
		var price := ""
		var cut := name_.rfind("  ·  ")
		if cut > 0 and name_.ends_with("¢"):
			price = name_.substr(cut + 5)
			name_ = name_.left(cut)
		var chosen := name_.ends_with("✔") or name_.begins_with("✔")
		var pick := name_.begins_with("✔ ") or name_.begins_with("○ ")
		name_ = name_.trim_prefix("✔ ").trim_prefix("○ ").trim_suffix("✔").strip_edges()
		_in = MarginContainer.new()
		_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side in [["left", 14], ["right", 14], ["top", 9], ["bottom", 9]]:
			_in.add_theme_constant_override("margin_" + side[0], side[1])
		add_child(_in)
		_in.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		_in.add_child(row)
		if a.has("colour"):
			var dot := Panel.new()
			dot.custom_minimum_size = Vector2(22, 22)
			dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.add_theme_stylebox_override("panel", Parts.box(a.colour, Color(1, 1, 1, 0.35), 11, 0))
			row.add_child(dot)
		if pick:
			Icon.make("tick" if chosen else "open", 16, CYAN if chosen else FAINT, row)
		var words := VBoxContainer.new()
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.add_theme_constant_override("separation", 0)
		row.add_child(words)
		var off := disabled and not chosen
		Parts.text(name_, 17, FAINT.lightened(0.15) if off else TEXT, words, true)
		var about: String = a.why if a.why and not chosen else a.info
		if about:
			Parts.text(about, 14, Color("b08c5a") if off else DIM, words, true)
		if price:
			var p := Parts.text(price, 18, FAINT if off else AMBER, row)
			p.add_theme_font_override("font", bold)
			p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if chosen and not pick:
			Icon.make("tick", 18, CYAN, row)
		if a.has("on"):
			var s := Switch.new()
			s.on = a.on
			row.add_child(s)
		if a.has("key"):
			KeyCap.make(a.key, row)
			row.move_child(row.get_child(-1), words.get_index() + 1)
		_in.minimum_size_changed.connect(_grow)
		_grow()

	func _grow() -> void:
		custom_minimum_size.y = maxf(_in.get_combined_minimum_size().y, 44.0)


## Lines of a menu text that begin with a tick or a ring become a list, with a small bar where they count something.
static func lines(words: String, size: int, parent: Node, first: Array) -> void:
	var plain := PackedStringArray()
	var count := RegEx.create_from_string("\\s*\\((\\d+)/(\\d+)( [a-z]+)?\\)?")
	var list: VBoxContainer
	var flush := func():
		var said := "\n".join(plain).strip_edges()
		plain.clear()
		if said:
			first.append(text(said, size, DIM, parent, true))
	for line in words.split("\n"):
		var done := line.begins_with("✔ ")
		if not done and not line.begins_with("○ "):
			plain.append(line)
			continue
		if list == null or not plain.is_empty():
			flush.call()
			list = VBoxContainer.new()
			list.add_theme_constant_override("separation", 5)
			parent.add_child(list)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		Icon.make("tick" if done else "open", 15, CYAN if done else FAINT, row)
		var what := line.substr(2)
		var m := count.search(what)
		if m:
			var rest := what.substr(m.get_end())
			if not m.get_string().ends_with(")"):
				rest = rest.trim_suffix(")")
			what = what.left(m.get_start()) + rest
		text(what, 16, TEXT if done else Color("c4bfe6"), row, true)
		if m:
			var b := bar(CYAN if done else AMBER, 4)
			b.size_flags_horizontal = Control.SIZE_SHRINK_END
			b.custom_minimum_size.x = 70
			b.max_value = maxf(1.0, float(m.get_string(2)))
			b.value = float(m.get_string(1))
			row.add_child(b)
			var n := text("%s/%s" % [m.get_string(1), m.get_string(2)], 14, DIM, row)
			n.custom_minimum_size.x = 46
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	flush.call()


static func heading(words: String, parent: Node) -> Label:
	var l := text(words, 14, DIM, parent)
	return l

## People and how close they are: [name, where, bond, whether they are the partner].
static func people(who: Array, parent: Node) -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 32)
	g.add_theme_constant_override("v_separation", 3)
	parent.add_child(g)
	for p in who:
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 10)
		g.add_child(row)
		text(p[0], 16, PINK.lightened(0.3) if p[3] else TEXT, row).custom_minimum_size.x = 62
		text(p[1], 14, DIM, row).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := bar(PINK if p[3] else CYAN if p[2] >= 60 else AMBER, 4)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.custom_minimum_size.x = 70
		b.value = p[2]
		row.add_child(b)
		var n := text(str(p[2]), 14, DIM, row)
		n.custom_minimum_size.x = 28
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

## Keys and what they do: [[keys], what].
static func keys(list: Array, parent: Node) -> void:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 6)
	parent.add_child(g)
	for k in list:
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(row)
		var caps := HBoxContainer.new()
		caps.custom_minimum_size.x = 92
		row.add_child(caps)
		for c in k[0]:
			KeyCap.make(c, caps)
		text(k[1], 15, DIM, row, true)
