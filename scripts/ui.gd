extends CanvasLayer
## HUD, menus and title screen.

const State = preload("res://scripts/state.gd")
const City = preload("res://scripts/city.gd")
const Districts = preload("res://scripts/districts.gd")
const Business = preload("res://scripts/business.gd")
const Tips = preload("res://scripts/stat_tips.gd")
const POST = preload("res://shaders/post.gdshader")
const INK := Color("0b0a1a")
const CYAN := Color("35f2e0")
const PINK := Color("ff3d8b")
const AMBER := Color("ffc04d")
const DIM := Color("a49fd0")

var main
var bold: Font
var medium: Font
var theme: Theme
var root: Control
var hud: Control
var title_screen: Control
var veil: ColorRect
var sheet: PanelContainer
var sheet_box: VBoxContainer
var sheet_scroll: ScrollContainer
var builder := Callable()
var note := ""
var game: Control = null
var toast_panel: PanelContainer
var toast_label: Label
var toast_time := 0.0
var prompt: Button
var job_label: Label
var money: Label
var clock: Label
var day: Label
var skills := {}
var rent: Label
var bars := {}
var minimap: Minimap
var name_edit: LineEdit
var cont_button: Button
var bg_desc: Label
var _center: CenterContainer
var _hint: Label
var _banner: Label
var _banner_time := 0.0
var _speech: Label
var choice := {"bg": "street", "look": "female", "fit": "techwear", "jk": "Magenta", "q": 2, "hair": "bob", "hc": "Teal"}
var _mirror: Control # the character on the title screen


## North is up. The small one follows the player, the big one shows the whole city.
class Minimap extends Control:
	const LETTERS := {"home": "H", "noodle": "N", "corp": "X", "club": "A", "ripper": "R", "den": "D", "courier": "P", "gym": "G", "loft": "L"}
	var main
	var whole := false
	var _mid := Vector2.ZERO
	var _span := 150.0

	func _put(p: Vector3) -> Vector2:
		return (Vector2(p.x, p.z) - _mid) / _span * size.x + size * 0.5

	## A mark at a place; on the small map it stays at the rim while the place is further away.
	func _held(p: Vector3, rim: float) -> Vector2:
		return _put(p).clamp(Vector2(rim, rim), size - Vector2(rim, rim))

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.063, 0.05, 0.15, 0.85))
		if main.st.s.is_empty() or main.player == null:
			return
		if not whole and main.room and main.room.has_method("draw_map"): # the Chromewire has a map of its own
			main.room.draw_map(self)
			return
		var me: Vector3 = main.street_pos()
		_span = 384.0 if whole else 150.0
		var lim := (384.0 - _span) * 0.5
		_mid = Vector2.ZERO if whole else Vector2(clampf(me.x, -lim, lim), clampf(me.z, -lim, lim))
		var font := get_theme_default_font()
		var per := size.x / _span
		var sea := _put(Vector3(-400, 0, 186))
		draw_rect(Rect2(sea, Vector2(900 * per, 400 * per)), Color("10303c"))
		for j in range(-Districts.HALF, Districts.HALF + 1):
			for i in range(-Districts.HALF, Districts.HALF + 1):
				var c := Color(Districts.LIST[Districts.letter(i, j)].c)
				draw_rect(Rect2(_put(Vector3(i * 40 - 15.5, 0, j * 40 - 15.5)), Vector2(31, 31) * per), c.darkened(0.45))
		for e in [[Districts.SHUT_EAST, Vector3(20, 0, 0), Vector2(11, 31)], [Districts.SHUT_SOUTH, Vector3(0, 0, 20), Vector2(31, 11)]]:
			for s in e[0]: # streets that were built over
				var q: Vector3 = Vector3(s.x * 40, 0, s.y * 40) + e[1]
				draw_rect(Rect2(_put(q - Vector3(e[2].x, 0, e[2].y) * 0.5), e[2] * per), Color(Districts.LIST[Districts.letter(s.x, s.y)].c).darkened(0.45))
		if whole:
			var at := {"C": Vector3(0, 0, 36), "R": Vector3(-139, 0, -26), "K": Vector3(-100, 0, 160), "L": Vector3(-139, 0, -140), "H": Vector3(58, 0, -140), "G": Vector3(139, 0, -140), "S": Vector3(139, 0, 4), "Q": Vector3(134, 0, 160)}
			for id in at:
				var mid: Vector3 = at[id]
				draw_string_outline(font, _put(mid) + Vector2(-90, 5), Districts.LIST[id].n, HORIZONTAL_ALIGNMENT_CENTER, 180, 15, 6, Color(0.03, 0.02, 0.08, 0.9))
				draw_string(font, _put(mid) + Vector2(-90, 5), Districts.LIST[id].n, HORIZONTAL_ALIGNMENT_CENTER, 180, 15, Color.WHITE)
				if not main.st.s.get("seen", {}).has(id):
					draw_string_outline(font, _put(mid) + Vector2(-90, 21), "not visited yet", HORIZONTAL_ALIGNMENT_CENTER, 180, 12, 5, Color(0.03, 0.02, 0.08, 0.9))
					draw_string(font, _put(mid) + Vector2(-90, 21), "not visited yet", HORIZONTAL_ALIGNMENT_CENTER, 180, 12, Color("ffd890"))
		for i in range(0, main.city.vendors.size(), 2): # they stand in pairs
			var p := _put(main.city.vendors[i].at.origin)
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color("5fd8ff"))
		for id in Districts.LIST:
			var p := _put(Districts.metro(id))
			if Rect2(Vector2.ZERO, size).grow(8).has_point(p):
				draw_circle(p, 7.5, Color("f4f1ff"))
				draw_string(font, p + Vector2(-8, 5), "M", HORIZONTAL_ALIGNMENT_CENTER, 16, 12, Color("0b0a1a"))
			if Districts.LIST[id].has("sight"):
				p = _put(Districts.sight(id))
				var c := Color(Districts.LIST[id].c).lightened(0.45)
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(6, 0), p + Vector2(0, 7), p + Vector2(-6, 0)]), c)
		for k in City.PLACES:
			var p := _put(City.door(k))
			if Rect2(Vector2.ZERO, size).grow(8).has_point(p):
				draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), Color(City.PLACES[k].c))
				draw_string(font, p + Vector2(-8, 5), LETTERS[k], HORIZONTAL_ALIGNMENT_CENTER, 16, 13, Color("0b0a1a"))
		for id in City.LED:
			var p := _put(main.city.doors[id].pos)
			if Rect2(Vector2.ZERO, size).grow(8).has_point(p):
				draw_circle(p, 8.0, Color({"order": "ffb850", "bones": "ff5a48"}[City.LED[id]]))
				draw_string(font, p + Vector2(-8, 5), {"order": "O", "bones": "D"}[City.LED[id]], HORIZONTAL_ALIGNMENT_CENTER, 16, 13, Color("0b0a1a"))
		for k in Business.LIST:
			var p := _put(main.city.doors[Business.LIST[k].door].pos)
			if Rect2(Vector2.ZERO, size).grow(8).has_point(p):
				var mine: bool = main.st.owns(k)
				draw_circle(p, 8.5, Color("0b0a1a"))
				draw_circle(p, 7.5, Color("50f090") if mine else Color("ffd84a"))
				draw_string(font, p + Vector2(-8, 5), "¢", HORIZONTAL_ALIGNMENT_CENTER, 16, 13, Color("0b0a1a"))
				if whole:
					var words: String = Business.title(k)
					var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
					var from := Vector2(clampf(p.x - wide * 0.5, 4.0, size.x - wide - 4.0), p.y - 12.0)
					draw_string_outline(font, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 5, Color(0.03, 0.02, 0.08, 0.95))
					draw_string(font, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("90ffbc") if mine else Color("ffe890"))
		for c in main.contacts:
			var p := _put(c.node.position)
			draw_circle(p, 3.5, Color("ffc04d"))
			if whole:
				draw_string_outline(font, p + Vector2(7, 4), c.data.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0.03, 0.02, 0.08, 0.9))
				draw_string(font, p + Vector2(7, 4), c.data.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffd890"))
		for c in main.seekers:
			if main.venues.Order.has(main.st.s, c.data.id):
				continue
			var p := _put(c.node.position)
			draw_circle(p, 3.5, Color("ff7a30"))
			if whole:
				draw_string_outline(font, p + Vector2(7, 4), c.data.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0.03, 0.02, 0.08, 0.9))
				draw_string(font, p + Vector2(7, 4), c.data.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffa878"))
		if not main.st.s.job.is_empty():
			var p := _held(City.door(main.st.s.job.to), 13)
			draw_rect(Rect2(p - Vector2(11, 11), Vector2(22, 22)), Color("ff8a30"), false, 3.0)
			if whole:
				var words := City.place_name(main.st.s.job.to)
				var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
				var from := Vector2(clampf(p.x - wide * 0.5, 4.0, size.x - wide - 4.0), p.y - 17.0 if p.y > 40.0 else p.y + 27.0)
				draw_string_outline(font, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 6, Color(0.03, 0.02, 0.08, 0.95))
				draw_string(font, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffb070"))
		var here := _put(me)
		var a: float = -main.player.rotation.y
		draw_colored_polygon(PackedVector2Array([here + Vector2(0, 9).rotated(a), here + Vector2(6, -6).rotated(a), here + Vector2(-6, -6).rotated(a)]), Color.WHITE)


func _box(bg: Color, border: Color, radius := 14, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s

func _make_theme() -> void:
	bold = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	medium = load("res://assets/fonts/ChakraPetch-Medium.ttf")
	theme = Theme.new()
	theme.default_font = medium
	theme.default_font_size = 17
	theme.set_stylebox("panel", "PanelContainer", _box(Color(0.055, 0.045, 0.13, 0.92), Color("38306b")))
	theme.set_stylebox("normal", "Button", _box(Color("1d1847"), Color("38306b"), 9, 10))
	theme.set_stylebox("hover", "Button", _box(Color("282063"), CYAN, 9, 10))
	theme.set_stylebox("pressed", "Button", _box(Color("12807a"), CYAN, 9, 10))
	theme.set_stylebox("disabled", "Button", _box(Color(0.09, 0.08, 0.2, 0.7), Color("2a2450"), 9, 10))
	theme.set_stylebox("focus", "Button", _box(Color.TRANSPARENT, AMBER, 9, 10))
	theme.set_color("font_color", "Button", Color("ece9ff"))
	theme.set_color("font_disabled_color", "Button", Color("7a75a0"))
	theme.set_stylebox("normal", "LineEdit", _box(INK, Color("38306b"), 9, 10))
	theme.set_color("font_color", "Label", Color("ece9ff"))
	theme.set_stylebox("panel", "TooltipPanel", _box(Color(0.055, 0.045, 0.13, 0.98), CYAN, 12, 14))

func _label(text: String, size := 17, color := Color("ece9ff"), parent: Node = null, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	if parent:
		parent.add_child(l)
	return l

func _button(text: String, cb: Callable, parent: Node) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

func build() -> void:
	_make_theme()
	var post_layer := CanvasLayer.new()
	post_layer.layer = 0
	add_child(post_layer)
	var post := ColorRect.new()
	var pm := ShaderMaterial.new()
	pm.shader = POST
	post.material = pm
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_layer.add_child(_full(post))
	layer = 1
	root = Control.new()
	root.theme = theme
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_full(root))
	_build_hud()
	veil = ColorRect.new()
	veil.color = Color(0.02, 0.015, 0.06, 0.55)
	veil.visible = false
	root.add_child(_full(veil))
	var center := CenterContainer.new()
	veil.add_child(_full(center))
	sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", _box(Color(0.055, 0.045, 0.13, 0.96), Color("4a3f8f"), 18, 24))
	center.add_child(sheet)
	_center = center
	_speech = _label("", 30, Color("f4f1ff"), root, medium)
	_hint = _label("Space  ·  Skip", 15, DIM, root)
	for l in [_speech, _hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.06, 0.9))
		l.add_theme_constant_override("outline_size", 10)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.visible = false
	_speech.offset_bottom = -92
	_hint.offset_bottom = -30
	sheet_scroll = ScrollContainer.new()
	sheet_scroll.custom_minimum_size = Vector2(540, 200)
	sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet.add_child(sheet_scroll)
	sheet_box = VBoxContainer.new()
	sheet_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_box.add_theme_constant_override("separation", 9)
	sheet_scroll.add_child(sheet_box)
	# wrapped text only knows its height after layout, so refit whenever it changes
	sheet_box.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	_build_title()
	toast_panel = PanelContainer.new()
	toast_panel.add_theme_stylebox_override("panel", _box(Color(0.055, 0.045, 0.13, 0.94), PINK))
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.visible = false
	toast_label = _label("", 17)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.custom_minimum_size = Vector2(520, 0)
	toast_panel.add_child(toast_label)
	root.add_child(toast_panel)
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_panel.offset_bottom = -100

func _build_hud() -> void:
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	root.add_child(_full(hud))
	var vit := PanelContainer.new()
	vit.position = Vector2(16, 16)
	hud.add_child(vit)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(250, 0)
	vit.add_child(v)
	money = _label("", 30, AMBER, v, bold)
	for n in [["food", "Food"], ["energy", "Energy"], ["clean", "Hygiene"], ["fun", "Fun"], ["social", "Social"]]:
		var row := Tips.Row.make(self, n[0], v)
		var l := _label(n[1], 14, DIM, row)
		l.custom_minimum_size = Vector2(68, 0)
		var p := ProgressBar.new()
		p.show_percentage = false
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE # the tooltip belongs to the row
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.custom_minimum_size = Vector2(0, 7)
		var bg := _box(Color("27215a"), Color.TRANSPARENT, 4, 0)
		var fill := _box(CYAN, Color.TRANSPARENT, 4, 0)
		p.add_theme_stylebox_override("background", bg)
		p.add_theme_stylebox_override("fill", fill)
		row.add_child(p)
		var num := _label("", 14, Color("ece9ff"), row)
		num.custom_minimum_size = Vector2(32, 0)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bars[n[0]] = {"bar": p, "fill": fill, "num": num}
	var sk := HBoxContainer.new()
	sk.add_theme_constant_override("separation", 12)
	v.add_child(sk)
	for k in Tips.SKILLS:
		skills[k] = _label("", 13, DIM, Tips.Row.make(self, k, sk))
	rent = _label("", 13, DIM, sk)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	hud.add_child(right)
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.offset_left = -236
	right.offset_right = -16
	right.offset_top = 16
	var cp := PanelContainer.new()
	right.add_child(cp)
	var cv := VBoxContainer.new()
	cp.add_child(cv)
	clock = _label("", 30, CYAN, cv, bold)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	day = _label("", 14, Color("ece9ff"), cv)
	day.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	minimap = Minimap.new()
	minimap.main = main
	minimap.custom_minimum_size = Vector2(220, 220)
	minimap.clip_contents = true
	right.add_child(minimap)
	_button("City map  [N]", func(): open_map(), right)
	_button("Goals & contacts  [Tab]", func(): main.open_goals(), right)
	_button("Settings & controls", func(): open_settings(), right)

	job_label = _label("", 20, AMBER, hud, bold)
	job_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	job_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	job_label.offset_top = 20
	_banner = _label("", 46, Color.WHITE, hud, bold)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = 92
	_banner.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.06, 0.9))
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.modulate.a = 0.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt = _button("", func(): main.interact(), hud)
	prompt.add_theme_stylebox_override("normal", _box(Color(0.055, 0.045, 0.13, 0.94), CYAN, 12, 14))
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt.offset_bottom = -28
	prompt.visible = false

func _picker(parent: Node, options: Array, key: String) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var group := ButtonGroup.new()
	for o in options:
		var b := Button.new()
		b.text = o[1]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = choice[key] == o[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			choice[key] = o[0]
			if key == "look" and choice.hair in State.OWN_HAIR.values(): # not chosen yet, so it goes with the body
				_style(State.OWN_HAIR[o[0]])
			_mirror.show_life(choice)
			bg_desc.text = State.BGS[choice.bg].d
			if key == "q":
				main.weather.apply_quality(o[0]))
		row.add_child(b)

## Hair on the title screen: one style at a time with arrows beside it, and a row of colours.
func _hair_picker(parent: Node) -> void:
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 40)
	parent.add_child(pair)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for side in [left, right]:
		side.add_theme_constant_override("separation", 8)
		pair.add_child(side)
	_label("Hairstyle", 14, DIM, left)
	var row := HBoxContainer.new()
	left.add_child(row)
	var names := State.HAIRS.keys()
	var step := func(by: int):
		_style(names[posmod(names.find(choice.hair) + by, names.size())])
		_mirror.show_life(choice)
	_button("‹", step.bind(-1), row).tooltip_text = "Previous hairstyle"
	_hair_name = _label("", 17, Color("ece9ff"), row)
	_hair_name.custom_minimum_size.x = 170
	_hair_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hair_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_button("›", step.bind(1), row).tooltip_text = "Next hairstyle"
	_style(choice.hair)
	_label("Hair colour", 14, DIM, right)
	var colours := HBoxContainer.new()
	colours.add_theme_constant_override("separation", 6)
	right.add_child(colours)
	var group := ButtonGroup.new()
	for k in State.DYES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(28, 38)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = choice.hc == k
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = k
		var fill := Color(State.DYES[k]).lightened(0.12)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := _box(fill, Color.WHITE if "pressed" in state else CYAN if state == "hover" else fill, 8, 4)
			box.set_border_width_all(3 if "pressed" in state else 1)
			b.add_theme_stylebox_override(state, box)
		b.pressed.connect(func():
			choice.hc = k
			_mirror.show_life(choice))
		colours.add_child(b)

var _hair_name: Label

func _style(name_: String) -> void:
	choice.hair = name_
	if _hair_name:
		_hair_name.text = State.HAIRS[name_][0]

func _build_title() -> void:
	title_screen = Control.new()
	root.add_child(_full(title_screen))
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.03, 0.025, 0.08, 0.93), Color(0.03, 0.025, 0.08, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 256
	gt.height = 4
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	title_screen.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 900
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	title_screen.add_child(v)
	v.position = Vector2(90, 60)
	v.custom_minimum_size = Vector2(440, 0)
	var head := Control.new() # the letters line up with the text below, the glow around them may stick out
	head.custom_minimum_size = Vector2(640, 89)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var logo := TextureRect.new()
	logo.texture = preload("res://assets/brand/title.png") # drawn at twice this size, for large screens
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(logo)
	logo.position = Vector2(-28, -20)
	logo.size = Vector2(696, 129)
	_mirror = preload("res://scripts/mirror.gd").new()
	title_screen.add_child(_mirror)
	_mirror.show_life(choice)
	var intro := _label("Lumina Nova charges rent every third day. Eat, sleep, hustle, make friends, and buy your way up to the Skyline Loft.", 17, Color("ece9ff"), v)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label("Your handle", 14, DIM, v)
	name_edit = LineEdit.new()
	name_edit.text = "Nyx"
	name_edit.max_length = 14
	v.add_child(name_edit)
	_label("Background", 14, DIM, v)
	_picker(v, State.BGS.keys().map(func(k): return [k, State.BGS[k].n]), "bg")
	var about := HBoxContainer.new()
	about.add_theme_constant_override("separation", 14)
	v.add_child(about)
	bg_desc = _label(State.BGS.street.d, 14, DIM, about)
	_label("What do these do?", 14, CYAN, Tips.Row.make(self, "skills", about))
	var pair := HBoxContainer.new() # side by side, so that everything fits on a low screen
	pair.add_theme_constant_override("separation", 40)
	v.add_child(pair)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for side in [left, right]:
		side.add_theme_constant_override("separation", 8)
		pair.add_child(side)
	_label("Character", 14, DIM, left)
	_picker(left, State.LOOKS.keys().map(func(k): return [k, State.LOOKS[k]]), "look")
	_label("Graphics", 14, DIM, right)
	_picker(right, [[0, "Low"], [1, "Medium"], [2, "High"], [3, "Ultra"]], "q")
	_label("Clothes", 14, DIM, v)
	_picker(v, State.FITS.keys().map(func(k): return [k, State.FITS[k][0]]), "fit")
	_label("Colour", 14, DIM, v)
	_picker(v, State.JACKETS.keys().map(func(k): return [k, k]), "jk")
	_hair_picker(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var go := _button("New life", func(): main.new_life(), row)
	go.add_theme_stylebox_override("normal", _box(PINK.darkened(0.25), PINK, 10, 14))
	go.add_theme_font_size_override("font_size", 22)
	cont_button = _button("Continue", func(): main.continue_life(), row)
	cont_button.add_theme_font_size_override("font_size", 22)
	var leave := _button("Quit", func(): main.quit_game(), row)
	leave.add_theme_font_size_override("font_size", 22)

func show_title(saved: Dictionary) -> void:
	title_screen.visible = true
	_mirror.show_life(choice)
	hud.visible = false
	cont_button.visible = not saved.is_empty()
	if not saved.is_empty():
		cont_button.text = "Continue (%s, day %d)" % [saved.name, int(saved.day)]

func show_hud() -> void:
	title_screen.visible = false
	hud.visible = true
	name_edit.release_focus()

func toast(text: String) -> void:
	toast_label.text = text
	toast_panel.visible = true
	toast_panel.reset_size()
	toast_time = 6.0

## The name of a district, for a few seconds after walking into it.
func banner(text: String, color: Color) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.45))
	_banner_time = 3.6

func open_map() -> void:
	if not sheet_open():
		open_sheet(func(): return {"title": "Lumina Nova", "text": "H Home Pod, P Couriers, X Helix, N Noodles, A Afterglow, D Data Den, G Gym, R Ripperdoc, L Loft, O The Last Order. ¢ a business: gold is for sale, green is yours. M metro, diamond something to do, yellow dot a contact, " + ("orange dot somebody who might join The Last Order, " if main.seekers else "") + "blue square vending machines, orange frame your parcel.", "map": true, "acts": []})

# ---------- sheets ----------
func sheet_open() -> bool:
	return veil.visible

func _clear() -> void:
	if waiting.get("game"): # explained, but never begun
		waiting.game.free()
	waiting = {}
	for c in sheet_box.get_children():
		sheet_box.remove_child(c)
		c.queue_free()

func open_sheet(b: Callable) -> void:
	builder = b
	note = ""
	veil.visible = true
	_draw_sheet()
	main.book.note("Menu: %s" % _title)

func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

var _title := "" # of the menu, for the log

func _draw_sheet() -> void:
	var d: Dictionary = builder.call()
	_title = "The life" if d.has("stats") else d.title # that title holds the name
	# beside the two people talking, instead of on top of them
	var talking: bool = main.scenes.other != null or main.scenes.stage.get("kind", "") in ["wardrobe", "table"]
	_center.anchor_left = 0.5 if talking else 0.0
	veil.color.a = 0.12 if talking else 0.55
	_clear()
	_wrap(_label(d.title, 30, CYAN, sheet_box, bold))
	if d.has("stats"):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 22)
		sheet_box.add_child(row)
		for k in d.stats:
			_label("%s %d" % [Tips.TIPS[k].n, Tips.value(main.st, k)], 17, Color("ece9ff"), Tips.Row.make(self, k, row))
	_wrap(_label(d.text, 17, DIM, sheet_box))
	if d.get("map", false):
		var m := Minimap.new()
		m.main = main
		m.whole = true
		var side := clampf(root.size.y - 300.0, 320.0, 640.0)
		m.custom_minimum_size = Vector2(side, side)
		m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		m.clip_contents = true
		sheet_box.add_child(m)
	for a in d.acts:
		var b := _button("%s\n%s" % [a.label, a.why if a.why else a.info], _run.bind(a), sheet_box)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = a.why != ""
	if note:
		_wrap(_label(note, 17, AMBER, sheet_box))
	_button("Leave (Esc)", close_sheet, sheet_box).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_fit.call_deferred()

func _fit() -> void:
	var h := sheet_box.get_combined_minimum_size().y
	sheet_scroll.custom_minimum_size.y = minf(h, root.size.y - 90)

func _run(a: Dictionary) -> void:
	main.book.note("Chosen: " + a.label)
	if a.has("scene") and (main.scenes.other or main.scenes.stage):
		await main.scenes.play(a.scene, a.get("say", ""))
		if main.scenes.leaving:
			return
	var r = a.run.call()
	main.after_action()
	if builder.is_valid() and game == null and veil.visible:
		if r is String:
			note = r
		_draw_sheet()

## What waits behind the instruction screen: {game} or nothing yet to begin, or empty while there is no such screen.
var waiting := {}

## A minigame explains itself first. It costs nothing and no clock runs until the player presses Start. `known` skips the explanation.
func show_game(g, known := false) -> void:
	g.brief()
	if known:
		waiting = {"game": g}
		begin_game()
		return
	var before := builder
	instruct(g.title, [["Goal", g.how], ["Controls", g.keys], ["Good to know", g.ends]], g)
	if before.is_valid():
		_button("Back", open_sheet.bind(before), sheet_box).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

## The instruction screen: `rows` of heading and text, and Start.
func instruct(title: String, rows: Array, g = null) -> void:
	builder = Callable()
	_clear()
	waiting = {"game": g}
	# where the game itself will be, so that whoever sits at a table stays in view
	var side: bool = g != null and g.aside
	_center.anchor_left = 0.5 if side else 0.0
	veil.color.a = 0.1 if side else 0.55
	veil.visible = true
	_wrap(_label(title, 30, CYAN, sheet_box, bold))
	for r in rows:
		if r[1]:
			_label(r[0], 15, AMBER, sheet_box, bold)
			_wrap(_label(r[1], 18, Color("ece9ff"), sheet_box))
	var go := _primary(_button("Start  (Space)", begin_game, sheet_box))
	go.custom_minimum_size.y = 52
	_fit.call_deferred()

## The main button of a screen.
func _primary(b: Button) -> Button:
	b.add_theme_stylebox_override("normal", _box(PINK.darkened(0.25), PINK, 10, 14))
	b.add_theme_font_size_override("font_size", 22)
	return b

func begin_game() -> void:
	if waiting.is_empty():
		return
	var g = waiting.game
	waiting = {}
	if g == null: # the Chromewire, which is there already
		close_sheet()
		return
	main.book.note("Minigame: " + g.title)
	builder = Callable()
	_clear()
	if not g.get("table"):
		main.scenes.part(false)
	_center.anchor_left = 0.5 if g.aside else 0.0
	veil.color.a = 0.1 if g.aside else 0.55
	veil.visible = true
	toast_panel.visible = false
	game = g
	g.setup()
	_wrap(_label(g.title, 30, CYAN, sheet_box, bold))
	_wrap(_label("%s %s" % [g.how, g.keys], 16, DIM, sheet_box))
	sheet_box.add_child(g)
	_button("Quit (Esc)", close_sheet, sheet_box).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_fit.call_deferred()
	main.after_action()

func close_sheet() -> void:
	var g = game
	game = null
	if g and not g.over:
		g.over = true
		g.quit()
	builder = Callable()
	_clear()
	veil.visible = false
	main.scenes.part()
	if g:
		main.after_action()

func open_settings() -> void:
	open_sheet(_settings)

func _settings() -> Dictionary:
	var acts := []
	for k in State.LOOKS:
		acts.append({"label": "Character: %s%s" % [State.LOOKS[k], "  ✔" if main.st.s.get("look", "female") == k else ""], "info": "", "why": "", "run": func(): main.set_look(k)})
	for i in 4:
		var names := ["Low", "Medium", "High", "Ultra"]
		var info := ["Fastest. Upscaled, no global illumination.", "Reflections and ambient occlusion.", "Global illumination, volumetric fog, TAA.", "Longer light bounce and reflections, 4x MSAA."]
		acts.append({"label": "Graphics: %s%s" % [names[i], "  ✔" if main.weather.quality == i else ""], "info": info[i], "why": "", "run": func(): main.set_quality(i)})
	acts.append({"label": "Fullscreen on or off  [F11]", "info": "", "why": "", "run": func(): main.toggle_fullscreen()})
	acts.append({"label": "Shake, rumble and lightning: %s" % ("on" if main.effects_on() else "off"), "info": "", "why": "", "run": func(): main.toggle_effects()})
	acts.append({"label": "Minigames: %s" % ("on" if main.st.games_on() else "off"), "info": "Jobs, netruns, lifting, dancing and gambling are played." if main.st.games_on() else "Jobs, netruns, lifting, dancing and gambling give an ordinary result at once.", "why": "", "run": func(): main.toggle_games()})
	acts.append({"label": "Sound on or off  [M]", "info": "", "why": "", "run": func(): main.audio.toggle_mute()})
	acts.append({"label": "Open the folder with the game logs", "info": "For finding out what went wrong. They stay on this computer.", "why": "", "run": _open_logs})
	acts.append({"label": "Save and return to title", "info": "", "why": "", "run": func(): main.to_title()})
	acts.append({"label": "Save and quit the game", "info": "", "why": "", "run": func(): main.quit_game()})
	return {"title": "Settings", "text": "W and S to walk forward and back, A and D to turn, or the arrow keys. Shift to sprint. The camera follows; drag with the mouse to look around, scroll to zoom. E to interact, N for the city map. Gamepad: left stick move, right stick look, A interact, B back. Rest the mouse on a meter or skill to see what it does. Time stops while a menu is open.", "acts": acts}

func _open_logs() -> String:
	var dir := ProjectSettings.globalize_path(main.Logbook.DIR)
	if OS.shell_open(dir) == OK:
		return "The folder opens in your file manager, perhaps behind this window. The newest file that starts with \"chromeside\" is this session."
	return "The folder did not open. It is here: " + dir

## Hides the menu and the meters while people act something out.
func scene_mode(on: bool) -> void:
	veil.visible = not on and builder.is_valid()
	hud.visible = not on
	_hint.visible = on
	if on:
		toast_panel.visible = false

## A line at the bottom of the screen. An empty speaker is a line without a name.
func say(speaker: String, text: String) -> void:
	_speech.visible = text != ""
	_speech.text = text if speaker == "" else "%s:  %s" % [speaker, text]

# ---------- per frame ----------
func update(dt: float) -> void:
	_banner_time -= dt
	_banner.modulate.a = move_toward(_banner.modulate.a, 1.0 if _banner_time > 0.0 else 0.0, dt * 2.0)
	if toast_time > 0:
		toast_time -= dt
		if toast_time <= 0:
			toast_panel.visible = false

func refresh() -> void:
	var s: Dictionary = main.st.s
	if s.is_empty():
		return
	money.text = "%d¢" % int(s.cr)
	for k in bars:
		var v: float = s[k]
		bars[k].bar.value = v
		bars[k].num.text = str(int(round(v)))
		bars[k].fill.bg_color = PINK if v < 25 else CYAN
	for k in skills:
		skills[k].text = "%s %d" % [Tips.TIPS[k].n, int(s.sk[k])]
	rent.text = "Rent owed %d¢" % int(s.debt) if s.debt > 0 else ""
	clock.text = "%02d:%02d" % [int(s.min) / 60, int(s.min) % 60]
	day.text = "Day %d · %s" % [int(s.day), "Rain" if s.weather else "Smog"]
	job_label.text = "Parcel for %s · %ds · %d¢" % [City.place_name(s.job.to), ceili(s.job.left), int(s.job.pay)] if not s.job.is_empty() else ""
	minimap.queue_redraw()
