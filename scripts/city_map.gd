extends Control
## The map, north up. The small one follows the player, the big one shows the whole city with names.

const City = preload("res://scripts/city.gd")
const Districts = preload("res://scripts/districts.gd")
const Business = preload("res://scripts/business.gd")
const W = preload("res://scripts/widgets.gd")
const PLACE := Color("f1f2f4")
const LETTERS := {"home": "H", "noodle": "N", "corp": "X", "club": "A", "ripper": "R", "den": "D", "courier": "P", "gym": "G", "loft": "L"}
const HALLS := {"order": ["O", "The Last Order"], "bones": ["B", "The Loaded Die"]}
const MIDDLE := {"C": Vector3(0, 0, 36), "R": Vector3(-139, 0, -26), "K": Vector3(-100, 0, 160), "L": Vector3(-139, 0, -140), "H": Vector3(58, 0, -140), "G": Vector3(139, 0, -140), "S": Vector3(139, 0, 4), "Q": Vector3(134, 0, 160)}
const DARK := Color(0.03, 0.035, 0.045, 0.92)
const PERSON := Color("f2b35b")
const SEEKER := Color("8fc7e8")
const VENDOR := Color("9aa3af")

var main
var whole := false
var _mid := Vector2.ZERO
var _span := 150.0
var _taken: Array[Rect2] = [] # by names and signs, so that no name lands on another

func _put(p: Vector3) -> Vector2:
	return (Vector2(p.x, p.z) - _mid) / _span * size.x + size * 0.5

## A mark at a place; on the small map it stays at the rim while the place is further away.
func _held(p: Vector3, rim: float) -> Vector2:
	return _put(p).clamp(Vector2(rim, rim), size - Vector2(rim, rim))

## One sign of the map, also used by the legend beside it.
static func sign_(on: Control, kind: String, p: Vector2, color := Color.WHITE, letter := "") -> void:
	var font := on.get_theme_default_font()
	match kind:
		"place":
			on.draw_style_box(W.box(color, DARK, 3, 0), Rect2(p - Vector2(9, 9), Vector2(18, 18)))
			on.draw_string(font, p + Vector2(-9, 5), letter, HORIZONTAL_ALIGNMENT_CENTER, 18, 13, W.INK)
		"round":
			on.draw_circle(p, 9.0, DARK, true, -1.0, true)
			on.draw_circle(p, 8.0, color, true, -1.0, true)
			on.draw_string(font, p + Vector2(-8, 5), letter, HORIZONTAL_ALIGNMENT_CENTER, 16, 13, W.INK)
		"ring":
			on.draw_circle(p, 9.5, DARK, true, -1.0, true)
			on.draw_arc(p, 7.8, 0, TAU, 32, color, 1.6, true)
			on.draw_string(font, p + Vector2(-8, 5), letter, HORIZONTAL_ALIGNMENT_CENTER, 16, 14, color)
		"sight":
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(6, 0), p + Vector2(0, 7), p + Vector2(-6, 0)]), color)
		"person":
			on.draw_circle(p, 5.0, DARK, true, -1.0, true)
			on.draw_circle(p, 4.0, color, true, -1.0, true)
		"vendor":
			on.draw_rect(Rect2(p - Vector2(2.5, 2.5), Vector2(5, 5)), color)
		"parcel":
			on.draw_rect(Rect2(p - Vector2(12, 12), Vector2(24, 24)), DARK, false, 5.0)
			on.draw_rect(Rect2(p - Vector2(12, 12), Vector2(24, 24)), color, false, 2.5)
		"block":
			on.draw_rect(Rect2(p - Vector2(9, 7), Vector2(18, 14)), color)

static func arrow(on: Control, p: Vector2, a: float) -> void:
	var tip := PackedVector2Array([Vector2(0, 11), Vector2(7.5, -8), Vector2(0, -4), Vector2(-7.5, -8)])
	for k in 4:
		tip[k] = p + tip[k].rotated(a)
	on.draw_colored_polygon(tip, Color.WHITE)
	tip.append(tip[0])
	on.draw_polyline(tip, W.INK, 1.5, true)

func _name(words: String, p: Vector2, size_: int, color: Color, gap := 11.0) -> void:
	var font := get_theme_default_font()
	var box := Vector2(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x, size_)
	var best := Rect2()
	var least := INF
	for at in [Vector2(-box.x * 0.5, -gap - box.y), Vector2(gap, -box.y * 0.5), Vector2(-gap - box.x, -box.y * 0.5), Vector2(-box.x * 0.5, gap),
			Vector2(gap * 0.6, -gap - box.y), Vector2(gap * 0.6, gap * 0.7), Vector2(-gap * 0.6 - box.x, -gap - box.y), Vector2(-gap * 0.6 - box.x, gap * 0.7)]:
		var r := Rect2(p + at, box)
		r.position = r.position.clamp(Vector2(4, 4), size - box - Vector2(4, 4))
		var hit := 0.0
		for t in _taken:
			hit += r.grow(2).intersection(t).get_area()
		if hit < least:
			least = hit
			best = r
		if hit == 0.0:
			break
	_taken.append(best)
	var base := best.position + Vector2(0, size_ * 0.86)
	draw_string_outline(font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 5, DARK)
	draw_string(font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, color)

func _block_colour(i: int, j: int) -> Color:
	var id: String = Districts.letter(i, j)
	var c := Color(Districts.LIST[id].c).lerp(Color("6a727e"), 0.6)
	if whole and not main.st.s.get("seen", {}).has(id):
		return c.lerp(Color("3a4048"), 0.6).darkened(0.62)
	return c.darkened(0.4)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.063, 0.075, 0.94))
	if main.st.s.is_empty() or main.player == null:
		return
	if not whole and main.room and main.room.has_method("draw_map"): # the Chromewire has a map of its own
		main.room.draw_map(self)
		_frame()
		return
	var me: Vector3 = main.street_pos()
	_span = 384.0 if whole else 150.0
	var lim := (384.0 - _span) * 0.5
	_mid = Vector2.ZERO if whole else Vector2(clampf(me.x, -lim, lim), clampf(me.z, -lim, lim))
	_taken.clear()
	var per := size.x / _span
	draw_rect(Rect2(_put(Vector3(-400, 0, 186)), Vector2(900 * per, 400 * per)), Color("16262e"))
	for j in range(-Districts.HALF, Districts.HALF + 1):
		for i in range(-Districts.HALF, Districts.HALF + 1):
			draw_rect(Rect2(_put(Vector3(i * 40 - 15.5, 0, j * 40 - 15.5)), Vector2(31, 31) * per), _block_colour(i, j))
	for e in [[Districts.SHUT_EAST, Vector3(20, 0, 0), Vector2(11, 31)], [Districts.SHUT_SOUTH, Vector3(0, 0, 20), Vector2(31, 11)]]:
		for s in e[0]: # streets that were built over
			var q: Vector3 = Vector3(s.x * 40, 0, s.y * 40) + e[1]
			draw_rect(Rect2(_put(q - Vector3(e[2].x, 0, e[2].y) * 0.5), e[2] * per), _block_colour(s.x, s.y))
	for i in range(0, main.city.vendors.size(), 2): # they stand in pairs
		sign_(self, "vendor", _put(main.city.vendors[i].at.origin), VENDOR)

	var names := [] # drawn last, over every sign: [words, where, size, colour]
	for id in Districts.LIST:
		_mark("round", Districts.metro(id), Color("f4f1ff"), "M")
		if Districts.LIST[id].has("sight"):
			_mark("sight", Districts.sight(id), W.TEXT)
	for k in City.PLACES:
		_mark("place", City.door(k), PLACE, LETTERS[k])
	for id in City.LED:
		_mark("place", main.city.doors[id].pos, PLACE, HALLS[City.LED[id]][0])
	for k in Business.LIST:
		var at: Vector3 = main.city.doors[Business.LIST[k].door].pos
		var mine: bool = main.st.owns(k)
		_mark("round" if mine else "ring", at, W.ACCENT, "¢")
		names.append([Business.title(k), at, 13, W.ACCENT if mine else W.DIM])
	for c in main.contacts:
		_mark("person", c.node.position, PERSON)
		names.append([c.data.n, c.node.position, 14, W.TEXT])
	for c in main.seekers:
		if not main.venues.Order.has(main.st.s, c.data.id):
			_mark("person", c.node.position, SEEKER)
			names.append([c.data.n, c.node.position, 14, SEEKER])
	if not main.st.s.job.is_empty():
		var p := _held(City.door(main.st.s.job.to), 14)
		sign_(self, "parcel", p, W.ALARM)
		if whole:
			_name(City.place_name(main.st.s.job.to), p, 15, W.TEXT, 15.0)
	if whole:
		for id in MIDDLE:
			_name(Districts.LIST[id].n, _put(MIDDLE[id]), 16, Color.WHITE if main.st.s.get("seen", {}).has(id) else W.DIM, 0.0)
		for n in names:
			_name(n[0], _put(n[1]), n[2], n[3])
	arrow(self, _put(me), -main.player.rotation.y)
	_frame()

func _mark(kind: String, at: Vector3, color: Color, letter := "") -> void:
	var p := _put(at)
	if Rect2(Vector2.ZERO, size).grow(9).has_point(p):
		sign_(self, kind, p, color, letter)
		_taken.append(Rect2(p - Vector2(8, 8), Vector2(16, 16)) if kind != "person" else Rect2(p - Vector2(4, 4), Vector2(8, 8)))

func _frame() -> void:
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), W.LINE, false, 1.0)


## What the signs mean, beside the big map.
class Legend extends HBoxContainer:
	const Map = preload("res://scripts/city_map.gd")
	var _col: VBoxContainer

	func fill(main) -> void:
		add_theme_constant_override("separation", 40)
		_col = W.column(self, 0, 6)
		W.heading("Places", _col)
		for k in City.PLACES:
			_row("place", PLACE, LETTERS[k], main.venues.menu(k).title.trim_suffix(" (sublet)"))
		for k in HALLS:
			_row("place", PLACE, HALLS[k][0], HALLS[k][1])
		_col = W.column(self, 0, 6)
		W.heading("Signs", _col)
		_row("ring", W.ACCENT, "¢", "Business for sale")
		_row("round", W.ACCENT, "¢", "Your business")
		_row("round", Color("f4f1ff"), "M", "Metro")
		_row("sight", W.TEXT, "", "Something to do")
		_row("vendor", VENDOR, "", "Vending machines")
		_row("person", PERSON, "", "Contact")
		if main.seekers:
			_row("person", SEEKER, "", "Might join The Last Order")
		if not main.st.s.job.is_empty():
			_row("parcel", W.ALARM, "", "Your parcel")
		_row("arrow", Color.WHITE, "", "You")
		if main.st.s.get("seen", {}).size() < Districts.LIST.size():
			_row("block", Color("22262c"), "", "Not visited yet")

	func _row(kind: String, color: Color, letter: String, words: String) -> void:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_col.add_child(row)
		var s := Control.new()
		s.custom_minimum_size = Vector2(26, 25)
		s.draw.connect(func():
			if kind == "arrow":
				Map.arrow(s, s.size * 0.5, PI)
			else:
				Map.sign_(s, kind, s.size * 0.5, color, letter))
		row.add_child(s)
		W.text(words, 17, W.TEXT, row).size_flags_vertical = Control.SIZE_SHRINK_CENTER
