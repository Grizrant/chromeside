extends CanvasLayer
## HUD, menus and title screen.

const State = preload("res://scripts/state.gd")
const City = preload("res://scripts/city.gd")
const Districts = preload("res://scripts/districts.gd")
const Business = preload("res://scripts/business.gd")
const Tips = preload("res://scripts/stat_tips.gd")
const W = preload("res://scripts/widgets.gd")
const Minimap = preload("res://scripts/city_map.gd")
const POST = preload("res://shaders/post.gdshader")
const INK := W.INK
const ACCENT := W.ACCENT
const DIM := W.DIM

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
var _head: VBoxContainer # the title, which stays while the rest scrolls
var _foot: HBoxContainer # the way out, likewise
var _around: VBoxContainer
var side_box: VBoxContainer # the second column of a page
var _dusk: TextureRect # darkens the street towards a menu at the side
var _right: Control # clock and small map, which make room for such a menu
var said: Label # the first words of the open menu
var pad := false # the last thing touched was a gamepad
var _prompt_key: W.KeyCap
var _leave_key: W.KeyCap
var builder := Callable()
var note := ""
var game: Control = null
var toast_panel: PanelContainer
var toast_label: Label
var toast_time := 0.0
var prompt: Button
var job_panel: PanelContainer
var job_label: Label
var _job_time: Label
var _job_pay: Label
var money: Label
var clock: Label
var day: Label
var skills := {}
var rent: Label
var bars := {}
var minimap: Minimap
var name_edit: LineEdit
var cont_button: Button
var _front: Control # the first page of the title screen
var _maker: Control # the second, where a new life is made
var _over: Label
var _saved := {}
var graphics_picked := false # on the title screen, so it counts for the saved life too
var bg_desc: Label
var _hint: Label
var _banner: Label
var _banner_time := 0.0
var _speech: Label
var _speaker: Label
var _talk: VBoxContainer
var _talk_shade: Control
var choice := {"bg": "street", "look": "female", "fit": "techwear", "jk": "Magenta", "q": 2, "hair": "bob", "hc": "Teal"}
var _mirror: Control # the character on the title screen


func _box(bg: Color, border: Color, radius := 3, pad_ := 12) -> StyleBoxFlat:
	return W.box(bg, border, radius, pad_)

func _make_theme() -> void:
	bold = _even(load("res://assets/fonts/Barlow-SemiBold.ttf"))
	medium = _even(load("res://assets/fonts/Barlow-Medium.ttf"))
	theme = Theme.new()
	theme.default_font = medium
	theme.default_font_size = 18
	theme.set_stylebox("panel", "PanelContainer", _plain(W.PANEL, 16))
	_dress(theme, "Button", W.FILL, W.TEXT, W.INK)
	theme.set_stylebox("normal", "LineEdit", _plain(W.FILL, 10))
	var typing := _box(W.FILL, ACCENT, 3, 10)
	theme.set_stylebox("focus", "LineEdit", typing)
	theme.set_color("font_color", "LineEdit", W.TEXT)
	theme.set_color("caret_color", "LineEdit", ACCENT)
	theme.set_color("selection_color", "LineEdit", Color(ACCENT, 0.35))
	theme.set_color("font_color", "Label", W.TEXT)
	theme.set_stylebox("panel", "TooltipPanel", _box(Color(W.PANEL, 0.98), W.LINE, 3, 16))
	for part in [["scroll", Color(1, 1, 1, 0.05)], ["grabber", Color(1, 1, 1, 0.25)], ["grabber_highlight", Color(1, 1, 1, 0.4)], ["grabber_pressed", Color(1, 1, 1, 0.55)]]:
		theme.set_stylebox(part[0], "VScrollBar", _plain(part[1], 2))

## Figures of one width, so that a clock or a sum does not wobble while it changes.
func _even(f: Font) -> Font:
	var v := FontVariation.new()
	v.base_font = f
	v.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
	return v

func _plain(bg: Color, pad_ := 12) -> StyleBoxFlat:
	var s := _box(bg, Color.TRANSPARENT, 3, pad_)
	s.set_border_width_all(0)
	return s

## The looks of a button in each of its states, for the theme or for one button.
func _dress(on, type: String, bg: Color, words: Color, words_on: Color) -> void:
	var looks := {"normal": _plain(bg, 10), "hover": _plain(bg.lightened(0.15) if bg.a == 1.0 else W.FILL_HOVER, 10), "pressed": _plain(W.TEXT, 10),
		"hover_pressed": _plain(Color.WHITE, 10), "disabled": _plain(Color(1, 1, 1, 0.03), 10), "focus": _box(Color.TRANSPARENT, ACCENT, 3, 10)}
	looks.focus.set_border_width_all(2)
	for k in looks:
		looks[k].content_margin_left = 16
		looks[k].content_margin_right = 16
		if on is Theme:
			on.set_stylebox(k, type, looks[k])
		else:
			on.add_theme_stylebox_override(k, looks[k])
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		var col: Color = words_on if "pressed" in c else W.FAINT if "disabled" in c else words
		if on is Theme:
			on.set_color(c, type, col)
		else:
			on.add_theme_color_override(c, col)

## The one button of a screen that most people came for.
func _primary(b: Button) -> Button:
	_dress(b, "", ACCENT, INK, INK)
	b.add_theme_font_override("font", bold)
	return b

func _label(text: String, size := 18, color := W.TEXT, parent: Node = null, font: Font = null) -> Label:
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

## A soft shadow over the street, dark at `from` and gone at `to` (0 to 1 across the picture), instead of a box behind the words.
func _shadow(parent: Node, from: Vector2, to: Vector2, dark: float, round_ := false) -> TextureRect:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(INK, dark), Color(INK, dark * 0.72), Color(INK, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL if round_ else GradientTexture2D.FILL_LINEAR
	t.fill_from = from
	t.fill_to = to
	t.width = 256
	t.height = 256
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r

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
	veil.color = Color(INK, 0.5)
	veil.visible = false
	root.add_child(_full(veil))
	_dusk = _shadow(veil, Vector2(1, 0), Vector2(0, 0), 0.8)
	_dusk.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_dusk.offset_left = -1000
	sheet = PanelContainer.new()
	veil.add_child(sheet)
	_talk_shade = _shadow(root, Vector2(0, 1), Vector2(0, 0), 0.85)
	_talk_shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_talk_shade.offset_top = -260
	_talk_shade.visible = false
	_talk = VBoxContainer.new()
	_talk.add_theme_constant_override("separation", 0)
	_talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_talk)
	_speaker = _label("", 20, ACCENT, _talk, bold)
	_speech = _label("", 29, W.TEXT, _talk, medium)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = _label("Space  ·  Skip", 16, DIM, root)
	for l in [_talk, _hint]:
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for l in [_speaker, _speech, _hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(INK, 0.55))
		l.add_theme_constant_override("outline_size", 5)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.visible = false
	_talk.offset_left = 160
	_talk.offset_right = -160
	_talk.offset_bottom = -84
	_hint.offset_bottom = -30
	_around = VBoxContainer.new()
	_around.add_theme_constant_override("separation", 20)
	sheet.add_child(_around)
	_head = VBoxContainer.new()
	_head.add_theme_constant_override("separation", 0)
	_around.add_child(_inset(_head))
	sheet_scroll = ScrollContainer.new()
	sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet_scroll.follow_focus = true
	_around.add_child(sheet_scroll)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 72)
	sheet_scroll.add_child(_inset(columns))
	sheet_box = W.column(columns, 0, 0)
	side_box = W.column(columns, 0, 8)
	side_box.size_flags_horizontal = Control.SIZE_FILL
	_foot = HBoxContainer.new()
	_foot.add_theme_constant_override("separation", 10)
	_around.add_child(_inset(_foot))
	# wrapped text only knows its height after layout, so refit whenever it changes
	for part in [_head, sheet_box, _foot]:
		part.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	_build_title()
	toast_panel = PanelContainer.new()
	var slip := _plain(Color(W.PANEL, 0.94), 14)
	slip.border_width_left = 3
	slip.border_color = ACCENT
	slip.content_margin_left = 20
	slip.content_margin_right = 20
	toast_panel.add_theme_stylebox_override("panel", slip)
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.visible = false
	toast_label = _label("", 18)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.custom_minimum_size = Vector2(520, 0)
	toast_panel.add_child(toast_label)
	root.add_child(toast_panel)
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_panel.offset_bottom = -104

const WIDE := 500.0 # a menu at the side
const GAME := 600.0 # a minigame and its explanation

## Room on the right of every part of a menu, for the scroll bar.
func _inset(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_right", 12)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(c)
	return m

func _build_hud() -> void:
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	root.add_child(_full(hud))
	var dark := _shadow(hud, Vector2(0, 0), Vector2(1, 0), 0.85, true)
	dark.size = Vector2(520, 460)
	var v := VBoxContainer.new()
	v.position = Vector2(32, 24)
	v.custom_minimum_size = Vector2(270, 0)
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(v)
	money = _label("", 36, W.TEXT, v, bold)
	rent = _label("", 17, W.ALARM, v)
	_space(v, 4)
	for n in [["food", "Food"], ["energy", "Energy"], ["clean", "Hygiene"], ["fun", "Fun"], ["social", "Social"]]:
		var row := Tips.Row.make(self, n[0], v)
		row.add_theme_constant_override("separation", 10)
		var icon := W.Icon.make(n[0], 16, W.TEXT, row)
		var word := _label(n[1], 17, W.TEXT, row)
		word.custom_minimum_size = Vector2(64, 0)
		var p := W.bar(W.TEXT, 4)
		row.add_child(p)
		var num := _label("", 17, W.TEXT, row)
		num.custom_minimum_size = Vector2(28, 0)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bars[n[0]] = {"bar": p, "fill": p.get_theme_stylebox("fill"), "num": num, "icon": icon}
	_space(v, 6)
	var sk := HBoxContainer.new()
	sk.add_theme_constant_override("separation", 20)
	v.add_child(sk)
	for k in Tips.SKILLS:
		var cell := Tips.Row.make(self, k, sk)
		cell.add_theme_constant_override("separation", 6)
		_label(Tips.TIPS[k].n, 17, DIM, cell)
		skills[k] = _label("", 17, W.TEXT, cell, bold)

	_right = Control.new()
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_full(_right))
	var dark2 := _shadow(_right, Vector2(1, 0), Vector2(0, 0), 0.85, true)
	dark2.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	dark2.offset_left = -500
	dark2.offset_bottom = 620
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_child(right)
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.offset_left = -264
	right.offset_right = -32
	right.offset_top = 24
	var now := HBoxContainer.new()
	now.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(now)
	day = _label("", 17, W.TEXT, now)
	day.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	day.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clock = _label("", 36, W.TEXT, now, bold)
	minimap = Minimap.new()
	minimap.main = main
	minimap.custom_minimum_size = Vector2(232, 232)
	minimap.clip_contents = true
	right.add_child(minimap)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	right.add_child(list)
	_way("N", "City map", func(): open_map(), list)
	_way("Tab", "Goals & contacts", func(): main.open_goals(), list)
	_way("Esc", "Settings & controls", func(): open_settings(), list)

	job_panel = PanelContainer.new()
	job_panel.add_theme_stylebox_override("panel", _plain(Color(W.PANEL, 0.88), 12))
	job_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	job_panel.visible = false
	hud.add_child(job_panel)
	job_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	job_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	job_panel.offset_top = 16
	var jr := HBoxContainer.new()
	jr.add_theme_constant_override("separation", 12)
	job_panel.add_child(jr)
	W.Icon.make("parcel", 20, W.TEXT, jr)
	job_label = _label("", 18, W.TEXT, jr, bold)
	_job_time = _label("", 22, ACCENT, jr, bold)
	_job_time.custom_minimum_size.x = 56
	_job_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_job_pay = _label("", 18, DIM, jr)
	_banner = _label("", 44, W.TEXT, hud, bold)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = 88
	_banner.add_theme_color_override("font_outline_color", Color(INK, 0.6))
	_banner.add_theme_constant_override("outline_size", 6)
	_banner.modulate.a = 0.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt = _button("", func(): main.interact(), hud)
	for k in ["normal", "hover", "pressed"]:
		var face := _plain(Color(W.PANEL, 0.88) if k == "normal" else Color("23272e"), 13)
		face.content_margin_left = 56
		face.content_margin_right = 20
		prompt.add_theme_stylebox_override(k, face)
	prompt.add_theme_font_size_override("font_size", 20)
	prompt.add_theme_color_override("font_pressed_color", W.TEXT)
	_prompt_key = W.KeyCap.make("E", prompt, 17, ACCENT)
	_prompt_key.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_prompt_key.grow_vertical = Control.GROW_DIRECTION_BOTH
	_prompt_key.offset_left = 13
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt.offset_bottom = -32
	prompt.visible = false

## A flat line with a key on it, under the small map.
func _way(key: String, words: String, cb: Callable, parent: Node) -> void:
	var b := _button("", cb, parent)
	b.custom_minimum_size.y = 32
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, _plain(Color.TRANSPARENT if k == "normal" else W.FILL_HOVER, 4))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	W.KeyCap.make(key, row, 14, DIM).custom_minimum_size.x = 38
	_label(words, 17, W.TEXT, row).size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.get_child(-1).vertical_alignment = VERTICAL_ALIGNMENT_CENTER

## What E does here. A gamepad shows its own button.
func offer(words: String) -> void:
	prompt.text = words
	_prompt_key.label.text = "A" if pad else "E"

func _picker(parent: Node, options: Array, key: String) -> void:
	var row := GridContainer.new()
	row.columns = 4
	row.add_theme_constant_override("h_separation", 4)
	row.add_theme_constant_override("v_separation", 4)
	parent.add_child(row)
	var group := ButtonGroup.new()
	for o in options:
		var b := Button.new()
		b.text = o[1]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = choice[key] == o[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(120 if options.size() > 4 else 95, 42)
		b.pressed.connect(func():
			choice[key] = o[0]
			if key == "look" and choice.hair in State.OWN_HAIR.values(): # not chosen yet, so it goes with the body
				_style(State.OWN_HAIR[o[0]])
			if _maker.visible: # the front page shows the saved life
				_mirror.show_life(choice)
			bg_desc.text = State.BGS[choice.bg].d
			if key == "q":
				graphics_picked = true
				main.weather.apply_quality(o[0]))
		row.add_child(b)

## One line of the page where a life is made: what it is about on the left, the choices beside it.
func _field(title: String, parent: Node) -> VBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	parent.add_child(row)
	var l := _label(title, 18, DIM, row)
	l.custom_minimum_size = Vector2(150, 42)
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return W.column(row, 0, 8)

## Hairstyles, one at a time with arrows beside it.
func _hair_style(parent: Node) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_field("Hairstyle", parent).add_child(row)
	var names := State.HAIRS.keys()
	var step := func(by: int):
		_style(names[posmod(names.find(choice.hair) + by, names.size())])
		_mirror.show_life(choice)
	_button("‹", step.bind(-1), row).tooltip_text = "Previous hairstyle"
	_hair_name = _label("", 18, W.TEXT, row)
	_hair_name.custom_minimum_size.x = 200
	_hair_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hair_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_button("›", step.bind(1), row).tooltip_text = "Next hairstyle"
	for b in [row.get_child(0), row.get_child(2)]:
		b.custom_minimum_size = Vector2(46, 42)
	_style(choice.hair)

## A row of colours to pick from, with the name of the picked one after them.
func _swatches(title: String, colours: Dictionary, key: String, parent: Node) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_field(title, parent).add_child(row)
	var now := _label(choice[key], 18, W.TEXT)
	var group := ButtonGroup.new()
	for k in colours:
		var b := Button.new()
		b.custom_minimum_size = Vector2(36, 42)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = choice[key] == k
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = k
		var fill := Color(colours[k]).lightened(0.12)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := _box(fill, Color.WHITE if state != "normal" else Color(1, 1, 1, 0.12), 3, 4)
			box.set_border_width_all(3 if "pressed" in state else 1)
			b.add_theme_stylebox_override(state, box)
		b.pressed.connect(func():
			choice[key] = k
			now.text = k
			_mirror.show_life(choice))
		row.add_child(b)
	row.add_child(now)
	now.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_space(row, 0)
	row.move_child(row.get_child(-1), now.get_index())

var _hair_name: Label

func _style(name_: String) -> void:
	choice.hair = name_
	if _hair_name:
		_hair_name.text = State.HAIRS[name_][0]

func _build_title() -> void:
	title_screen = Control.new()
	root.add_child(_full(title_screen))
	var shade := _shadow(title_screen, Vector2(0, 0), Vector2(1, 0), 0.97)
	shade.texture.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	shade.texture.gradient.colors = PackedColorArray([Color(INK, 0.97), Color(INK, 0.9), Color(INK, 0.0)])
	shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 1250
	_mirror = preload("res://scripts/mirror.gd").new()
	title_screen.add_child(_mirror)
	_build_front()
	_build_maker()
	var version := _label("Build %s" % ProjectSettings.get_setting("application/config/version", ""), 15, W.FAINT, title_screen)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.offset_left = 96
	version.offset_bottom = -28

func _page() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	title_screen.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.offset_left = 96
	v.offset_right = 96
	return v

func _logo(parent: Node, scale_: float) -> void:
	var head := Control.new() # the letters line up with the text below, the glow around them may stick out
	head.custom_minimum_size = Vector2(640, 89) * scale_
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(head)
	var logo := TextureRect.new()
	logo.texture = preload("res://assets/brand/title.png") # drawn at twice this size, for large screens
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(logo)
	logo.position = Vector2(-28, -20) * scale_
	logo.size = Vector2(696, 129) * scale_

func _space(parent: Node, high: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = high
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)

func _build_front() -> void:
	var v := _page()
	_front = v
	_logo(v, 1.0)
	_space(v, 2)
	var intro := _label("Lumina Nova charges rent every third day. Eat, sleep, hustle, make friends, and buy your way up to the Skyline Loft.", 20, DIM, v)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_space(v, 28)
	var list := W.column(v, 392, 6)
	list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cont_button = _button("Continue", func(): main.continue_life(), list)
	_fresh_button = _button("New life", func(): make_life(true), list)
	var leave := _button("Quit", func(): main.quit_game(), list)
	for b in [cont_button, _fresh_button, leave]:
		b.custom_minimum_size.y = 56
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 21)
	_space(v, 28)
	W.heading("Graphics", v)
	_picker(v, [[0, "Low"], [1, "Medium"], [2, "High"], [3, "Ultra"]], "q")

var _fresh_button: Button

func _build_maker() -> void:
	var v := _page()
	_maker = v
	v.visible = false
	v.add_theme_constant_override("separation", 20)
	_label("New life", 44, W.TEXT, v, bold)
	name_edit = LineEdit.new()
	name_edit.text = "Nyx"
	name_edit.max_length = 14
	name_edit.custom_minimum_size = Vector2(300, 42)
	name_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_field("Your handle", v).add_child(name_edit)
	var past := _field("Background", v)
	_picker(past, State.BGS.keys().map(func(k): return [k, State.BGS[k].n]), "bg")
	bg_desc = _label(State.BGS.street.d, 17, W.TEXT, past)
	_label("What do Tech, Body and Charm do?", 17, ACCENT, Tips.Row.make(self, "skills", past))
	_picker(_field("Character", v), State.LOOKS.keys().map(func(k): return [k, State.LOOKS[k]]), "look")
	_picker(_field("Clothes", v), State.FITS.keys().map(func(k): return [k, State.FITS[k][0]]), "fit")
	_swatches("Colour", State.JACKETS, "jk", v)
	_hair_style(v)
	_swatches("Hair colour", State.DYES, "hc", v)
	_space(v, 6)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var back := _button("Back", func(): make_life(false), row)
	var go := _primary(_button("Start this life", func(): main.new_life(), row))
	for b in [back, go]:
		b.custom_minimum_size = Vector2(140 if b == back else 240, 54)
		b.add_theme_font_size_override("font_size", 20)
	_over = _label("", 17, ACCENT, row)
	_over.size_flags_vertical = Control.SIZE_SHRINK_CENTER

## Goes to the page where a new life is made, or back to the front page.
func make_life(on: bool) -> void:
	_front.visible = not on
	_maker.visible = on
	name_edit.release_focus()
	if on or _saved.is_empty():
		_mirror.show_life(choice)
	else:
		_mirror.show_saved(_saved)

func show_title(saved: Dictionary) -> void:
	title_screen.visible = true
	hud.visible = false
	_saved = saved
	cont_button.visible = not saved.is_empty()
	_over.text = ""
	if not saved.is_empty():
		cont_button.text = "Continue  ·  %s, day %d" % [saved.name, int(saved.day)]
		_over.text = "This replaces %s, day %d." % [saved.name, int(saved.day)]
	_primary(_fresh_button if saved.is_empty() else cont_button)
	if not saved.is_empty():
		_dress(_fresh_button, "", W.FILL, W.TEXT, INK)
		_fresh_button.remove_theme_font_override("font")
	make_life(false)

func show_hud() -> void:
	title_screen.visible = false
	hud.visible = true
	name_edit.release_focus()

func toast(text: String) -> void:
	toast_label.text = text
	toast_panel.visible = true
	toast_panel.modulate.a = 0.0
	toast_panel.reset_size()
	toast_time = 6.0

## The name of a district, for a few seconds after walking into it.
func banner(text: String, _color: Color) -> void:
	_banner.text = text
	_banner_time = 3.6

func open_map() -> void:
	if not sheet_open():
		open_sheet(_map)

func _map() -> Dictionary:
	return {"title": "Lumina Nova", "page": "map", "text": "", "map": true, "acts": []}

# ---------- sheets ----------
func sheet_open() -> bool:
	return veil.visible

func _clear() -> void:
	if waiting.get("game"): # explained, but never begun
		waiting.game.free()
	waiting = {}
	for part in [_head, sheet_box, side_box, _foot]:
		for c in part.get_children():
			part.remove_child(c)
			c.queue_free()
	_head.get_parent().visible = false
	_foot.get_parent().visible = false
	side_box.visible = false
	sheet_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said = null

## Where the menu stands: "side" is a panel along the right edge, "page" takes the whole screen, "mid" floats in the middle.
func _stand(how: String, wide: float) -> void:
	_how = how
	var paper := _plain(W.PANEL, 32)
	paper.content_margin_right = 20 # the rest is beside the scroll bar
	paper.set_corner_radius_all(3 if how == "mid" else 0)
	sheet_scroll.custom_minimum_size = Vector2(wide + 12, 0)
	_dusk.visible = how == "side"
	_right.visible = how == "mid"
	veil.color.a = {"side": 0.0, "page": 0.0, "mid": 0.6}[how]
	match how:
		"side":
			sheet.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
			sheet.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
			sheet.offset_left = 0
		"page":
			paper.bg_color = INK
			var rim := maxf(64.0, (root.size.x - PAGE) * 0.5)
			paper.content_margin_left = rim
			paper.content_margin_right = rim - 12
			sheet_scroll.custom_minimum_size.x = 0
			_full(sheet)
		"mid":
			sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
			sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	sheet.add_theme_stylebox_override("panel", paper)
	_make_room((wide + 64) * 0.5 if how == "side" else 0.0)

## What stands in the middle moves over to the middle of what a panel at the side leaves free.
func _make_room(by: float) -> void:
	_banner.visible = by == 0.0
	for c in [toast_panel, job_panel]:
		c.offset_left = -by
		c.offset_right = -by

const PAGE := 1320.0 # the widest a page gets
var _how := "side"

func open_sheet(b: Callable) -> void:
	builder = b
	note = ""
	if not veil.visible:
		sheet.modulate.a = 0.0
		create_tween().tween_property(sheet, "modulate:a", 1.0, 0.12)
	veil.visible = true
	_draw_sheet()
	sheet_scroll.scroll_vertical = 0
	main.book.note("Menu: %s" % _title)

func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

var _title := "" # of the menu, for the log

func _draw_sheet() -> void:
	var d: Dictionary = builder.call()
	_title = "The life" if d.has("stats") else d.title # that title holds the name
	_clear()
	_stand("page" if d.has("page") else "side", minf(d.get("wide", WIDE), 640.0))
	if d.has("page"):
		_tabs(d.page)
		side_box.visible = true
		side_box.custom_minimum_size.x = 420
	else:
		_titled(d.title)
	if d.has("stats"):
		_label(d.title, 24, W.TEXT, side_box, bold)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 36)
		side_box.add_child(row)
		for k in d.stats:
			var cell := Tips.Row.make(self, k, row)
			var pair := W.column(cell, 0, -4)
			pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_label(str(Tips.value(main.st, k)), 30, W.TEXT, pair, bold)
			_label(Tips.TIPS[k].n, 17, DIM, pair)
		_space(side_box, 12)
	var first := []
	W.lines(d.text, 18, sheet_box, first)
	if first:
		said = first[0]
	if d.text:
		_space(sheet_box, 18)
	for g in d.get("people", []):
		W.heading(g[0], side_box)
		W.people(g[1], W.column(side_box, 0, 10))
	if d.get("map", false):
		var m := Minimap.new()
		m.main = main
		m.whole = true
		var side := clampf(root.size.y - 214.0, 320.0, 800.0)
		m.custom_minimum_size = Vector2(side, side)
		m.clip_contents = true
		sheet_box.add_child(m)
		sheet_box.size_flags_horizontal = Control.SIZE_FILL
		var key := Minimap.Legend.new()
		side_box.add_child(key)
		key.fill(main)
	for p in d.get("picks", []):
		_pick_row(p)
		_space(sheet_box, 20)
	for a in d.acts:
		if a.get("scene", []) and a.scene[0] == "wear" and a.scene[1].get_slice(":", 0) in ["jk", "lc", "hc"]:
			var dyes: Dictionary = State.DYES if a.scene[1].begins_with("hc") else State.JACKETS
			if dyes.has(a.scene[1].get_slice(":", 1)):
				a.colour = Color(dyes[a.scene[1].get_slice(":", 1)]).lightened(0.1)
		var b := W.Entry.make(a, bold)
		b.pressed.connect(_run.bind(a))
		sheet_box.add_child(b)
	if d.has("keys"):
		_label("Controls", 24, W.TEXT, side_box, bold)
		W.keys(d.keys, W.column(side_box, 0))
		_space(side_box, 4)
		_wrap(_label(d.about, 16, DIM, side_box))
	if note:
		var slip := PanelContainer.new()
		var face := _plain(W.FILL, 14)
		face.border_width_left = 3
		face.border_color = ACCENT
		slip.add_theme_stylebox_override("panel", face)
		_wrap(_label(note, 18, W.TEXT, slip))
		_space(sheet_box, 16)
		sheet_box.add_child(slip)
		_show_end.call_deferred(slip)
	_foot.get_parent().visible = true
	_leave_key = _face(_button("", close_sheet, _foot), "Close" if d.has("page") else "Leave", "B" if pad else "Esc")
	for a in d.get("foot", []):
		_button(a[0], a[1], _foot)
	_fit.call_deferred()

## The result of what was just done must not be hidden below the edge.
func _show_end(what: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(what) and what.is_inside_tree():
		sheet_scroll.ensure_control_visible(what)

func _titled(words: String) -> void:
	_wrap(_label(words, 34, W.TEXT, _head, bold))
	_head.get_parent().visible = true

## The three pages about the whole life share one bar at the top.
func _tabs(open: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	_head.add_child(row)
	for t in [["map", "Map", func(): open_sheet(_map)], ["goals", "Goals", func(): main.open_goals()], ["settings", "Settings", func(): open_sheet(_settings)]]:
		var b := _button(t[1], t[2], row)
		for k in ["normal", "hover", "pressed"]:
			var face := _plain(Color.TRANSPARENT, 0)
			face.content_margin_bottom = 10
			face.set_corner_radius_all(0)
			if t[0] == open:
				face.border_width_bottom = 3
				face.border_color = ACCENT
			b.add_theme_stylebox_override(k, face)
		b.add_theme_font_override("font", bold)
		b.add_theme_font_size_override("font_size", 28)
		b.add_theme_color_override("font_color", W.TEXT if t[0] == open else W.FAINT)
		b.add_theme_color_override("font_pressed_color", W.TEXT)
	var now := _label("%s   %s   %s" % [day.text, clock.text, money.text], 18, DIM, row)
	now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	now.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	now.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	W.rule(_head)
	_head.get_parent().visible = true

## A button with its key drawn on it.
func _face(b: Button, words: String, key: String) -> W.KeyCap:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ink: Color = b.get_theme_color("font_color")
	var cap := W.KeyCap.make(key, row, 15, ink)
	var l := _label(words, 18, ink, row)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(132, 46)
	return cap

## One of several, side by side: {"name", "options": [[words, on, what to do]], "info"}.
func _pick_row(p: Dictionary) -> void:
	_label(p.name, 19, W.TEXT, sheet_box)
	_space(sheet_box, 8)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	sheet_box.add_child(row)
	for o in p.options:
		var b := _button(o[0], func():
			o[2].call()
			main.after_action()
			_draw_sheet(), row)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if o[1]:
			for k in ["normal", "hover"]:
				b.add_theme_stylebox_override(k, b.get_theme_stylebox("pressed"))
			for k in ["font_color", "font_hover_color"]:
				b.add_theme_color_override(k, INK)
	if p.get("info", ""):
		_space(sheet_box, 8)
		_wrap(_label(p.info, 16, DIM, sheet_box))

func _fit() -> void:
	if _how != "mid": # these always have the height of the screen
		return
	var h := sheet_box.get_combined_minimum_size().y
	var rest := 64.0
	for part in [_head, _foot]:
		if part.get_parent().visible:
			rest += part.get_combined_minimum_size().y + 20
	sheet_scroll.custom_minimum_size.y = minf(h, root.size.y - 48 - rest)

## Up and down choose in a menu, on the keyboard and on a gamepad. The first press only shows where the choice stands,
## so that nobody buys something by hurrying through a scene.
func _unhandled_input(e: InputEvent) -> void:
	if not sheet_open() or game or main.scenes.active or get_viewport().gui_get_focus_owner():
		return
	if e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up"):
		for b in sheet_box.get_children():
			if b is W.Entry and not b.disabled:
				b.grab_focus()
				get_viewport().set_input_as_handled()
				return

func _input(e: InputEvent) -> void:
	var was := pad
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.4:
		pad = true
	elif e is InputEventKey or e is InputEventMouseButton:
		pad = false
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A and sheet_open() and not main.scenes.active:
		var held := get_viewport().gui_get_focus_owner() as BaseButton # Godot itself only takes Enter and Space
		if held and not held.disabled:
			get_viewport().set_input_as_handled()
			held.pressed.emit()
			return
	if pad != was and is_instance_valid(_leave_key):
		_leave_key.label.text = "B" if pad else "Esc"

func _run(a: Dictionary) -> void:
	main.book.note("Chosen: " + a.label)
	var held := get_viewport().gui_get_focus_owner()
	var at := held.get_index() if held is W.Entry else -1
	if a.has("scene") and (main.scenes.other or main.scenes.stage):
		at = -1
		await main.scenes.play(a.scene, a.get("say", ""))
		if main.scenes.leaving:
			return
	var r = a.run.call()
	main.after_action()
	if builder.is_valid() and game == null and veil.visible:
		if r is String:
			note = r
		var down := sheet_scroll.scroll_vertical
		_draw_sheet()
		_stay.call_deferred(down)
		var again = sheet_box.get_child(at) if at >= 0 and at < sheet_box.get_child_count() else null
		if again is W.Entry and not again.disabled:
			again.grab_focus()

## A long list stays where it was when something in it was chosen.
func _stay(down: int) -> void:
	await get_tree().process_frame
	sheet_scroll.scroll_vertical = down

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
		_button("Back", open_sheet.bind(before), _foot).custom_minimum_size = Vector2(110, 48)

## The instruction screen: `rows` of heading and text, and Start.
func instruct(title: String, rows: Array, g = null) -> void:
	builder = Callable()
	_clear()
	waiting = {"game": g}
	# where the game itself will be, so that whoever sits at a table stays in view
	var side: bool = g != null and g.aside
	_stand("side" if side else "mid", GAME)
	veil.visible = true
	_titled(title)
	for r in rows:
		if r[1]:
			_label(r[0], 17, DIM, sheet_box)
			_wrap(_label(r[1], 20, W.TEXT, sheet_box))
			_space(sheet_box, 16)
	_foot.get_parent().visible = true
	var go := _primary(_button("", begin_game, _foot))
	_face(go, "Start", "A" if pad else "Space")
	go.custom_minimum_size = Vector2(170, 48)
	if pad:
		go.focus_mode = Control.FOCUS_ALL
		go.grab_focus()
	_fit.call_deferred()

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
	_stand("side" if g.aside else "mid", GAME)
	veil.visible = true
	toast_panel.visible = false
	game = g
	g.setup()
	_titled(g.title)
	_wrap(_label("%s %s" % [g.how, g.keys], 17, DIM, sheet_box))
	_space(sheet_box, 14)
	sheet_box.add_child(g)
	_foot.get_parent().visible = true
	_leave_key = _face(_button("", close_sheet, _foot), "Quit", "B" if pad else "Esc")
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
	_right.visible = true
	_make_room(0.0)
	main.scenes.part()
	if g:
		main.after_action()

func open_settings() -> void:
	open_sheet(_settings)

func _settings() -> Dictionary:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	var info := ["Fastest. Upscaled, no global illumination.", "Reflections and ambient occlusion.", "Global illumination, volumetric fog, TAA.", "Longer light bounce and reflections, 4x MSAA."]
	var names := ["Low", "Medium", "High", "Ultra"]
	return {"title": "Settings", "page": "settings", "text": "",
		"picks": [
			{"name": "Character", "options": State.LOOKS.keys().map(func(k): return [State.LOOKS[k], main.st.s.get("look", "female") == k, func(): main.set_look(k)])},
			{"name": "Graphics", "info": info[main.weather.quality], "options": range(4).map(func(i): return [names[i], main.weather.quality == i, func(): main.set_quality(i)])}],
		"acts": [
			_toggle("Fullscreen", full, "", main.toggle_fullscreen, "F11"),
			_toggle("Sound", not main.audio.muted, "", main.audio.toggle_mute, "M"),
			_toggle("Shake, rumble and lightning", main.effects_on(), "", main.toggle_effects),
			_toggle("Minigames", main.st.games_on(), "Jobs, netruns, lifting, dancing and gambling are played." if main.st.games_on() else "Jobs, netruns, lifting, dancing and gambling give an ordinary result at once.", main.toggle_games),
			{"label": "Open the folder with the game logs", "info": "For finding out what went wrong. They stay on this computer.", "why": "", "run": _open_logs}],
		"keys": [[["W", "S"], "Walk"], [["E"], "Interact"], [["Tab"], "Goals and contacts"],
			[["A", "D"], "Turn"], [["N"], "City map"], [["Esc"], "Close, or settings"],
			[["Shift"], "Sprint"], [["Drag"], "Look around"], [["Up", "Down"], "Choose in a menu"],
			[["Scroll"], "Zoom"], [["Space"], "Skip a scene"], [["Enter"], "Take the choice"]],
		"about": "The arrow keys walk and turn too. Gamepad: left stick moves, right stick looks, A interacts, B goes back. Rest the mouse on a meter or skill to see what it does. Time stops while a menu is open.",
		"foot": [["Save and return to title", func(): main.to_title()], ["Save and quit", func(): main.quit_game()]]}

func _toggle(name_: String, on: bool, info: String, cb: Callable, key := "") -> Dictionary:
	var a := {"label": "%s: %s" % [name_, "on" if on else "off"], "name": name_, "on": on, "info": info, "why": "", "run": cb}
	return a.merged({"key": key}) if key else a

func _open_logs() -> String:
	var dir := ProjectSettings.globalize_path(main.Logbook.DIR)
	if OS.shell_open(dir) == OK:
		return "The folder opens in your file manager, perhaps behind this window. The newest file that starts with \"chromeside\" is this session."
	return "The folder did not open. It is here: " + dir

## Hides the menu and the meters while people act something out.
func scene_mode(on: bool) -> void:
	veil.visible = not on and builder.is_valid()
	hud.visible = not on
	_talk_shade.visible = on
	_hint.visible = on
	if on:
		_hint.text = "%s  ·  Skip" % ("A" if pad else "Space")
		toast_panel.visible = false

## A line at the bottom of the screen. An empty speaker is a line without a name.
func say(speaker: String, text: String) -> void:
	_speech.visible = text != ""
	_speech.text = text
	_speaker.visible = text != "" and speaker != ""
	_speaker.text = speaker

# ---------- per frame ----------
func update(dt: float) -> void:
	_banner_time -= dt
	_banner.modulate.a = move_toward(_banner.modulate.a, 1.0 if _banner_time > 0.0 else 0.0, dt * 2.0)
	for k in bars:
		var b: Dictionary = bars[k]
		b.bar.value = move_toward(b.bar.value, b.get("goal", 0.0), dt * maxf(12.0, absf(b.bar.value - b.get("goal", 0.0)) * 5.0))
	if toast_time > 0:
		toast_time -= dt
		toast_panel.modulate.a = move_toward(toast_panel.modulate.a, 1.0 if toast_time > 0.35 else 0.0, dt * 5.0)
		if toast_time <= 0:
			toast_panel.visible = false

func refresh() -> void:
	var s: Dictionary = main.st.s
	if s.is_empty():
		return
	money.text = "%s¢" % thousands(int(s.cr))
	for k in bars:
		var v: float = s[k]
		var low := v < 25
		bars[k].goal = v
		bars[k].bar.step = 0.1
		bars[k].num.text = str(int(round(v)))
		bars[k].num.add_theme_color_override("font_color", W.ALARM if low else W.TEXT)
		bars[k].icon.color = W.ALARM if low else W.TEXT
		bars[k].fill.bg_color = W.ALARM if low else W.TEXT
	for k in skills:
		skills[k].text = str(int(s.sk[k]))
	rent.visible = s.debt > 0
	rent.text = "Rent owed %s¢" % thousands(int(s.debt)) if s.debt > 0 else ""
	clock.text = "%02d:%02d" % [int(s.min) / 60, int(s.min) % 60]
	day.text = "Day %d · %s" % [int(s.day), "Rain" if s.weather else "Smog"]
	job_panel.visible = not s.job.is_empty()
	job_label.text = City.place_name(s.job.to) if s.job else ""
	if s.job:
		var left := ceili(s.job.left)
		_job_time.text = "%d:%02d" % [left / 60, left % 60]
		_job_time.add_theme_color_override("font_color", W.ALARM if left <= 15 else ACCENT)
		_job_pay.text = "%d¢" % int(s.job.pay)
		job_panel.offset_top = 150.0 if main.room and main.room.has_method("draw_map") else 16.0 # under the panel of the Chromewire
	minimap.queue_redraw()

static func thousands(n: int) -> String:
	var t := str(absi(n))
	for i in range(t.length() - 3, 0, -3):
		t = t.insert(i, ",")
	return ("-" if n < 0 else "") + t
