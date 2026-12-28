extends RefCounted
## The fronts of the businesses a player can own (business.gd): over each door something large that tells from the
## end of the street what is behind it. Built after everything else and without the city's dice, so nothing else moves.
## Every piece hangs on the wall or from it, because the pavement is only two metres deep.

const M := preload("res://scripts/mesh_lib.gd")
const Kit := preload("res://scripts/city_kit.gd")
const Business := preload("res://scripts/business.gd")
## Turns something that stands upright so that it faces the street.
const FLAT := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))

var city
var kit: Kit

func _init(of) -> void:
	city = of
	kit = of.kit

func build() -> void:
	for key in Business.LIST:
		var b: Dictionary = Business.LIST[key]
		var d: Dictionary = city.doors[b.door]
		# on the wall over the door, z out into the street
		var f := Transform3D(Basis(Vector3.UP, atan2(d.out.x, d.out.z)), Vector3(d.pos.x, 0, d.pos.z) - d.out * 1.15)
		var c := Color(b.c)
		call("_" + key, f, c)
		city._light(f * Vector3(0, 7.0, 3.4), c.lerp(Color.WHITE, 0.25), 2.6, 11.0, 1.0)
		_notices(key, f)
	for id in city.LED:
		if city.LED[id] == "bones":
			var d: Dictionary = city.doors[id]
			_bones(Transform3D(Basis(Vector3.UP, atan2(d.out.x, d.out.z)), Vector3(d.pos.x, 0, d.pos.z) - d.out * 1.15), d.color)

## The den in Red Light does not advertise. It has one die that always shows the same face, and a lamp over a peephole.
func _bones(f: Transform3D, c: Color) -> void:
	kit.box(Vector3(4.4, 0.92, 0.14), kit.dark, f.translated_local(Vector3(0, 4.55, 1.02)), Kit.STRUCTURE)
	kit.text("LOADED DIE", 0.58, kit.glow(c, 2.2), f.translated_local(Vector3(0, 4.53, 1.12)))
	kit.bar(f * Vector3(0, 5.0, 0.1), f * Vector3(0, 5.35, 1.3), 0.08, kit.rusty)
	var at := f.translated_local(Vector3(0, 6.9, 1.5)) * Transform3D(Basis.from_euler(Vector3(0.18, 0.5, 0.32)), Vector3.ZERO)
	kit.put(M.rounded_box(2.0, 2.0, 2.0, 0.3, 0.2), _paint("a01c24", 0.3), at.translated_local(Vector3(0, -1.0, 0)), Kit.STRUCTURE)
	for p in [Vector2(-0.52, 0.55), Vector2(-0.52, 0), Vector2(-0.52, -0.55), Vector2(0.52, 0.55), Vector2(0.52, 0), Vector2(0.52, -0.55)]:
		for turn in [0.0, PI / 2, -PI / 2]:
			var face := at * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
			kit.put(M.cylinder(0.17, 0.17, 0.04, 20), kit.glow(Color("ffe8c8"), 1.8), face.translated_local(Vector3(p.x, p.y, 1.0)) * Transform3D(FLAT, Vector3.ZERO), Kit.GLOW)
	_line(f, [Vector3(0, 7.9, 1.4), Vector3(0, 8.9, 1.2), Vector3(0, 9.1, 0.1)], 0.05, kit.steel)
	# the peephole, and the lamp that says whether somebody is in
	kit.box(Vector3(0.7, 0.24, 0.08), kit.dark, f.translated_local(Vector3(0, 2.55, 0.42)), Kit.STRUCTURE)
	kit.box(Vector3(0.56, 0.1, 0.04), kit.glow(Color("ffd890"), 2.4), f.translated_local(Vector3(0, 2.55, 0.47)), Kit.GLOW)
	kit.put(M.sphere(0.16), kit.glow(c, 4.0), f.translated_local(Vector3(1.55, 3.4, 0.5)), Kit.GLOW)
	city._light(f * Vector3(0, 5.6, 3.0), c, 2.2, 9.0, 1.0)

## Two signs in one spot: FOR SALE, and OPEN once somebody has bought it. main.gd shows the one that is true.
func _notices(key: String, f: Transform3D) -> void:
	kit.box(Vector3(2.5, 0.62, 0.1), kit.dark, f.translated_local(Vector3(0, 5.42, 1.02)), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.bar(f * Vector3(s * 1.1, 5.42, 0.2), f * Vector3(s * 1.1, 5.42, 1.0), 0.04, kit.steel)
	# the name once more, in front of the pipes and older signs that hang by some of the doors
	var name_: String = Business.LIST[key].n
	kit.box(Vector3(maxf(2.7, name_.length() * 0.42 + 0.6), 0.92, 0.14), kit.dark, f.translated_local(Vector3(0, 4.55, 1.02)), Kit.STRUCTURE)
	kit.text(name_, 0.58, kit.glow(Color(Business.LIST[key].c), 2.2), f.translated_local(Vector3(0, 4.53, 1.12)))
	for s in [-1.0, 1.0]:
		kit.bar(f * Vector3(s * 1.2, 4.55, 0.4), f * Vector3(s * 1.2, 4.55, 1.0), 0.04, kit.steel)
	var pair := []
	for e in [["FOR SALE", Color("ffd84a")], ["OPEN", Color("50f090")]]:
		var t := TextMesh.new()
		t.text = e[0]
		t.font = city.font
		t.font_size = 32
		t.pixel_size = 0.42 / 32.0
		t.depth = 0.04
		var mi := M.add(city, t, M.neon(e[1], 2.4), Vector3.ZERO, false)
		mi.transform = f.translated_local(Vector3(0, 5.41, 1.09))
		mi.visibility_range_end = 90.0
		mi.visible = pair.is_empty()
		pair.append(mi)
	city.notices[key] = pair

func _paint(c: String, rough := 0.4, metal := 0.0) -> Dictionary:
	return kit.worn(Color(c), rough, metal, 0.12)

## A sheet of steel in a frame that carries the rest, w wide, from y up, with a line of light around it.
func _board(f: Transform3D, y: float, w: float, h: float, skin: Dictionary, light: Dictionary) -> void:
	kit.box(Vector3(w, h, 0.18), skin, f.translated_local(Vector3(0, y + h * 0.5, 0.95)), Kit.STRUCTURE)
	for s in [-0.5, 0.5]:
		kit.box(Vector3(0.14, h + 0.28, 0.3), kit.dark, f.translated_local(Vector3(s * w, y + h * 0.5, 0.95)), Kit.STRUCTURE)
		kit.box(Vector3(w + 0.28, 0.14, 0.3), kit.dark, f.translated_local(Vector3(0, y + (s + 0.5) * h, 0.95)), Kit.STRUCTURE)
		kit.box(Vector3(0.05, h - 0.2, 0.05), light, f.translated_local(Vector3(s * (w - 0.3), y + h * 0.5, 1.07)), Kit.GLOW)
		kit.box(Vector3(w - 0.25, 0.05, 0.05), light, f.translated_local(Vector3(0, y + h * 0.5 + s * (h - 0.3), 1.07)), Kit.GLOW)
		for yy in [y + 0.5, y + h - 0.5]:
			kit.bar(f * Vector3(s * (w - 0.6), yy, 0.1), f * Vector3(s * (w - 0.6), yy, 0.9), 0.06, kit.steel)

func _ball(f: Transform3D, at: Vector3, size: Vector3, skin, group := Kit.STRUCTURE) -> void:
	kit.put(M.sphere(1.0), skin, f.translated_local(at) * Transform3D(Basis.from_scale(size), Vector3.ZERO), group)

func _line(f: Transform3D, points: Array, r: float, skin, group := Kit.STRUCTURE) -> void:
	for k in points.size() - 1:
		kit.bar(f * points[k], f * points[k + 1], r, skin, group, 8)

## A microphone as tall as a floor, sending out rings.
func _radio(f: Transform3D, c: Color) -> void:
	_board(f, 6.0, 6.4, 5.2, _paint("1c1a30", 0.5, 0.3), kit.glow(c, 2.0))
	var chrome := _paint("b8bcc8", 0.22, 0.85)
	var mid := Vector3(0, 9.1, 1.75)
	kit.put(M.capsule(0.78, 2.3), chrome, f.translated_local(mid), Kit.STRUCTURE)
	for k in 7:
		kit.put(M.torus(0.76, 0.84), kit.dark, f.translated_local(mid + Vector3(0, -0.6 + k * 0.2, 0)))
	kit.box(Vector3(0.1, 2.0, 0.1), chrome, f.translated_local(mid + Vector3(0, 0, 0.78)), Kit.STRUCTURE)
	_line(f, [Vector3(-1.05, 9.3, 1.75), Vector3(-1.05, 8.2, 1.75), Vector3(-0.6, 7.65, 1.75), Vector3(0.6, 7.65, 1.75), Vector3(1.05, 8.2, 1.75), Vector3(1.05, 9.3, 1.75)], 0.09, chrome)
	_line(f, [Vector3(0, 7.65, 1.75), Vector3(0, 6.9, 1.75)], 0.12, chrome)
	kit.box(Vector3(1.9, 0.62, 0.3), _paint("a01828"), f.translated_local(Vector3(0, 6.6, 1.35)), Kit.STRUCTURE)
	kit.text("ON AIR", 0.42, kit.glow(Color("ffe8e0"), 2.6), f.translated_local(Vector3(0, 6.6, 1.52)))
	for s in [-1.0, 1.0]:
		for n in 3: # waves
			var arc := []
			for k in 9:
				var a := lerpf(-0.85, 0.85, k / 8.0)
				arc.append(mid + Vector3(s * cos(a) * (1.35 + n * 0.55), sin(a) * (1.35 + n * 0.55), -0.45))
			_line(f, arc, 0.05, kit.glow([c, Color("ff5aa8"), Color("35f2e0")][n], 2.8 - n * 0.5), Kit.GLOW)

## Three reels that stopped on the right number, and the dice that brought it.
func _casino(f: Transform3D, c: Color) -> void:
	var gold := _paint("c89a3a", 0.28, 0.85)
	_board(f, 6.1, 6.6, 3.9, _paint("5a0f1c"), kit.glow(c, 2.4))
	for k in 3:
		var x := (k - 1) * 1.95
		kit.put(M.rounded_box(1.75, 2.7, 0.7, 0.2, 0.1), gold, f.translated_local(Vector3(x, 6.7, 1.35)), Kit.STRUCTURE)
		kit.put(M.cylinder(1.1, 1.1, 1.4, 24), _paint("948c7c", 0.6), f.translated_local(Vector3(x, 8.05, 1.05)) * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), Kit.STRUCTURE)
		kit.text("7", 1.7, kit.glow(Color("e0142a"), 1.3), f.translated_local(Vector3(x, 8.05, 2.16)))
	for k in 22: # bulbs along the top and the bottom
		for y in [6.38, 9.72]:
			kit.put(M.sphere(0.08), kit.glow(Color("ffd890"), 3.4 if k % 2 else 1.4), f.translated_local(Vector3(-3.05 + k * 0.29, y, 1.2)), Kit.GLOW)
	for d in [[-1.0, 0.35, 0.3], [0.85, -0.5, -0.2]]:
		var at := f.translated_local(Vector3(d[0], 10.95, 1.0)) * Transform3D(Basis.from_euler(Vector3(0.3, d[1], d[2])), Vector3.ZERO)
		kit.put(M.rounded_box(1.35, 1.35, 1.35, 0.22, 0.14), _paint("d02034", 0.2), at.translated_local(Vector3(0, -0.67, 0)), Kit.STRUCTURE)
		for p in [Vector2(-0.36, 0.36), Vector2(0.36, -0.36), Vector2(0, 0), Vector2(0.36, 0.36), Vector2(-0.36, -0.36)]:
			kit.put(M.sphere(0.12), kit.glow(Color("fff4e4"), 1.4), at.translated_local(Vector3(p.x, p.y, 0.64)), Kit.GLOW)

## A tank with a window in it, and the last drop that never falls.
func _water(f: Transform3D, c: Color) -> void:
	for s in [-1.0, 1.0]:
		var x: float = s * 2.5
		kit.put(M.cylinder(0.95, 0.95, 3.6, 24), kit.steel, f.translated_local(Vector3(x, 7.9, 1.05)), Kit.STRUCTURE)
		kit.put(M.sphere(0.95), kit.steel, f.translated_local(Vector3(x, 9.7, 1.05)), Kit.STRUCTURE)
		kit.put(M.sphere(0.95), kit.steel, f.translated_local(Vector3(x, 6.1, 1.05)), Kit.STRUCTURE)
		for y in [6.5, 7.9, 9.3]:
			kit.put(M.torus(0.93, 1.03), kit.rusty, f.translated_local(Vector3(x, y, 1.05)), Kit.STRUCTURE)
		kit.box(Vector3(0.5, 2.6, 0.12), kit.dark, f.translated_local(Vector3(x, 7.9, 1.98)), Kit.STRUCTURE)
		kit.box(Vector3(0.34, 1.7, 0.06), kit.glow(c, 1.8), f.translated_local(Vector3(x, 7.55, 2.04)), Kit.GLOW)
		_line(f, [Vector3(x, 9.9, 1.05), Vector3(x, 10.9, 1.05), Vector3(0, 10.9, 1.05)], 0.2, kit.pipe)
	kit.put(M.torus(0.34, 0.5), _paint("b02a20"), f.translated_local(Vector3(0, 11.2, 1.05)), Kit.STRUCTURE)
	kit.put(M.cylinder(0.3, 0.22, 0.7, 16), kit.steel, f.translated_local(Vector3(0, 10.45, 1.05)), Kit.STRUCTURE)
	# the drop
	_ball(f, Vector3(0, 7.7, 1.25), Vector3(1.0, 1.0, 0.8), kit.glow(c, 1.5), Kit.GLOW)
	kit.put(M.cylinder(0.02, 0.93, 1.75, 24), kit.glow(c, 1.5), f.translated_local(Vector3(0, 8.95, 1.25)) * Transform3D(Basis.from_scale(Vector3(1, 1, 0.8)), Vector3.ZERO), Kit.GLOW)
	_ball(f, Vector3(-0.36, 7.95, 1.95), Vector3(0.14, 0.34, 0.08), kit.glow(Color.WHITE, 3.0), Kit.GLOW)
	kit.box(Vector3(6.8, 0.16, 1.6), kit.rusty, f.translated_local(Vector3(0, 5.95, 0.9)), Kit.STRUCTURE)

## A full moon with a crane before it, and lanterns under the eaves.
func _tea(f: Transform3D, c: Color) -> void:
	var red := _paint("8a2018", 0.35)
	kit.put(M.cylinder(2.3, 2.3, 0.3, 48), kit.glow(c, 1.3), f.translated_local(Vector3(0, 8.6, 1.0)) * Transform3D(FLAT, Vector3.ZERO), Kit.GLOW)
	kit.put(M.torus(2.25, 2.5), _paint("4a2c18"), f.translated_local(Vector3(0, 8.6, 1.05)) * Transform3D(FLAT, Vector3.ZERO), Kit.STRUCTURE)
	for m in [[-0.9, 9.5, 0.4], [0.8, 9.9, 0.25], [1.2, 7.6, 0.32]]: # seas
		_ball(f, Vector3(m[0], m[1], 1.14), Vector3(m[2], m[2], 0.03), kit.glow(Color("e8b868"), 0.9), Kit.GLOW)
	var ink := _paint("2a1c24", 0.7)
	_ball(f, Vector3(0.1, 8.2, 1.3), Vector3(0.75, 0.26, 0.12), ink)
	_line(f, [Vector3(0.75, 8.3, 1.3), Vector3(1.15, 8.75, 1.3), Vector3(1.1, 9.15, 1.3), Vector3(1.65, 9.1, 1.3)], 0.07, ink)
	for k in 6: # wings
		var a := 1.0 + k * 0.2
		_line(f, [Vector3(0.2 - k * 0.1, 8.3, 1.3), Vector3(0.2 - k * 0.1 + cos(a) * 1.5, 8.3 + sin(a) * 1.5, 1.32)], 0.09, ink)
	_line(f, [Vector3(-0.6, 8.15, 1.3), Vector3(-1.75, 7.7, 1.3)], 0.05, ink)
	# a beam under it with the lanterns
	kit.box(Vector3(7.0, 0.2, 0.3), red, f.translated_local(Vector3(0, 6.05, 1.35)), Kit.STRUCTURE)
	for s in [-1.0, 1.0]:
		kit.bar(f * Vector3(s * 3.2, 6.05, 0.1), f * Vector3(s * 3.2, 6.05, 1.3), 0.08, red)
		for k in 2:
			var x: float = s * (2.4 + k * 0.95)
			kit.bar(f * Vector3(x, 6.0, 1.35), f * Vector3(x, 5.5, 1.35), 0.02, kit.cable_mat)
			_ball(f, Vector3(x, 5.05, 1.35), Vector3(0.42, 0.48, 0.42), kit.glow(Color("ff5a30"), 1.1), Kit.GLOW)
			for y in [4.6, 5.5]:
				kit.put(M.cylinder(0.2, 0.2, 0.1, 14), kit.dark, f.translated_local(Vector3(x, y, 1.35)))

## A closed eye, and the rings one sinks through behind it.
func _dream(f: Transform3D, c: Color) -> void:
	var white := _paint("d8dce8", 0.2, 0.2)
	kit.put(M.cylinder(2.7, 2.7, 0.3, 48), _paint("171428", 0.3), f.translated_local(Vector3(0, 8.7, 0.7)) * Transform3D(FLAT, Vector3.ZERO), Kit.STRUCTURE)
	for n in 4:
		kit.put(M.torus(2.62 - n * 0.42, 2.72 - n * 0.42), kit.glow(c.lerp(Color("5ae0ff"), n / 3.0), 2.6 - n * 0.5), f.translated_local(Vector3(0, 8.7, 1.35 - n * 0.14)) * Transform3D(FLAT, Vector3.ZERO), Kit.GLOW)
	var lid := []
	for k in 11:
		var a := PI + PI * k / 10.0
		lid.append(Vector3(cos(a) * 1.15, 8.95 + sin(a) * 0.62, 1.5))
	_line(f, lid, 0.09, kit.glow(Color("fff0ff"), 3.0), Kit.GLOW)
	for k in 5: # lashes
		var a := PI + PI * (k + 1) / 6.0
		var from := Vector3(cos(a) * 1.15, 8.95 + sin(a) * 0.62, 1.5)
		_line(f, [from, from + Vector3(cos(a) * 0.4, -0.38, 0)], 0.06, kit.glow(Color("fff0ff"), 3.0), Kit.GLOW)
	for s in [-1.0, 1.0]: # a white frame around the door
		kit.put(M.rounded_box(0.36, 5.5, 1.1, 0.16, 0.08), white, f.translated_local(Vector3(s * 2.0, 0.2, 0.55)), Kit.STRUCTURE)
		kit.box(Vector3(0.06, 5.0, 0.06), kit.glow(c, 2.4), f.translated_local(Vector3(s * 1.79, 2.9, 1.05)), Kit.GLOW)

## Honeycomb, some of it full and lit, and the ones who filled it.
func _hive(f: Transform3D, c: Color) -> void:
	var wax := _paint("a8701c", 0.45)
	var r := 0.72
	for row in 5:
		for k in 5 - absi(row - 2):
			var x := (k - (4 - absi(row - 2)) * 0.5) * r * 1.8
			var y := 8.7 + (row - 2) * r * 1.56
			var full := (row * 3 + k * 2) % 5 < 3
			var out := 0.9 + 0.22 * ((row * 5 + k * 3) % 3)
			var at := f.translated_local(Vector3(x, y, out)) * Transform3D(FLAT, Vector3.ZERO)
			kit.put(M.cylinder(r, r, 0.7, 6), wax, at, Kit.STRUCTURE)
			kit.put(M.cylinder(r * 0.8, r * 0.8, 0.04, 6), kit.glow(c, 1.7 if full else 0.35), at.translated_local(Vector3(0, 0.36, 0)), Kit.GLOW)
			if full and row == 1: # honey runs down
				kit.put(M.capsule(0.1, 0.9 + 0.3 * k), kit.glow(c, 1.5), f.translated_local(Vector3(x + 0.2, y - 0.9, out + 0.42)), Kit.GLOW)
	for b in [[-2.6, 10.6, 0.5], [2.7, 9.9, -0.4], [2.5, 7.0, 0.2]]:
		_bee(f.translated_local(Vector3(b[0], b[1], 1.9)) * Transform3D(Basis(Vector3.BACK, b[2]) * Basis(Vector3.UP, 0.5), Vector3.ZERO), 0.42)

func _bee(at: Transform3D, r: float) -> void:
	_ball(at, Vector3.ZERO, Vector3(1.5, 1, 1) * r, _paint("e8a820", 0.3))
	for x in [-0.6, 0.0, 0.6]:
		kit.put(M.cylinder(r * (1.03 - absf(x) * 0.13), r * (1.03 - absf(x) * 0.13), r * 0.3, 18), kit.dark, at.translated_local(Vector3(x * r, 0, 0)) * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), Kit.STRUCTURE)
	_ball(at, Vector3(1.6, 0.1, 0) * r, Vector3(0.55, 0.6, 0.6) * r, kit.dark)
	for s in [-1.0, 1.0]:
		_ball(at, Vector3(2.0, 0.25, s * 0.3) * r, Vector3(0.14, 0.14, 0.14) * r, kit.glow(Color("60e8ff"), 3.0), Kit.GLOW)
		_ball(at, Vector3(-0.1, 1.3, s * 0.7) * r, Vector3(0.5, 0.95, 0.08) * r, kit.glow(Color("d8f4ff"), 0.9), Kit.GLOW)

## A bird of old plate, with the fire under it.
func _forge(f: Transform3D, c: Color) -> void:
	var plate := [_paint("7a3a20", 0.45, 0.6), _paint("a85a24", 0.4, 0.7), _paint("c88a34", 0.35, 0.8)]
	_ball(f, Vector3(0, 8.1, 1.3), Vector3(0.62, 1.15, 0.45), plate[1])
	_line(f, [Vector3(0, 8.9, 1.35), Vector3(0.1, 9.7, 1.45), Vector3(0.35, 10.1, 1.5)], 0.28, plate[1])
	_ball(f, Vector3(0.45, 10.25, 1.5), Vector3(0.42, 0.34, 0.32), plate[2])
	kit.put(M.cylinder(0.01, 0.17, 0.6, 8), plate[2], f.translated_local(Vector3(1.0, 10.15, 1.5)) * Transform3D(Basis(Vector3.BACK, -PI / 2 - 0.25), Vector3.ZERO), Kit.STRUCTURE)
	_ball(f, Vector3(0.55, 10.35, 1.78), Vector3.ONE * 0.08, kit.glow(Color("ffe0a0"), 5.0), Kit.GLOW)
	_line(f, [Vector3(-0.1, 7.6, 1.78), Vector3(0.0, 8.8, 1.78), Vector3(0.12, 9.7, 1.76), Vector3(0.4, 10.2, 1.84), Vector3(0.85, 10.16, 1.72)], 0.05, kit.glow(Color("ffc860"), 3.0), Kit.GLOW)
	for k in 3:
		_line(f, [Vector3(0.25 - k * 0.12, 10.5, 1.5), Vector3(0.0 - k * 0.35, 11.2 - k * 0.12, 1.5)], 0.05, kit.glow(c, 3.0), Kit.GLOW)
	for s in [-1.0, 1.0]:
		for k in 8: # feathers, each a bent strip with a hot edge
			var a := 1.25 - k * 0.2
			var long := 3.1 - absf(k - 2.0) * 0.22
			var root := Vector3(s * 0.45, 8.75 - k * 0.12, 1.2)
			var way := Vector3(s * cos(a), sin(a), 0)
			var at := f * Transform3D(Basis(Vector3.BACK, (a - PI / 2) * s), root + way * long * 0.5)
			kit.put(M.rounded_box(0.44, long, 0.08, 0.14, 0.03), plate[k % 3], at.translated_local(Vector3(0, -long * 0.5, 0.03 * (k % 2))), Kit.STRUCTURE)
			_line(f, [root + way * 0.9 + Vector3(0, 0, 0.14), root + way * (long - 0.25) + Vector3(0, 0, 0.14)], 0.03, kit.glow(c.lerp(Color("ffd060"), k / 8.0), 3.2), Kit.GLOW)
	for k in 5: # tail
		var x := (k - 2) * 0.34
		_line(f, [Vector3(x * 0.4, 7.2, 1.25), Vector3(x * 1.6, 6.1 + absf(x) * 0.3, 1.25)], 0.08, kit.glow(c.lerp(Color("ffd060"), 0.25 * (k % 3)), 2.2), Kit.GLOW)
	kit.box(Vector3(6.4, 0.22, 1.2), kit.rusty, f.translated_local(Vector3(0, 5.95, 0.65)), Kit.STRUCTURE)

## One in a million is blue. This one is four metres long.
func _lobster(f: Transform3D, c: Color) -> void:
	var shell := _paint("1f62c8", 0.22, 0.25)
	var light := _paint("5aa8f0", 0.25, 0.2)
	var g := f.translated_local(Vector3(0, 8.2, 1.3))
	_board(f, 5.95, 6.2, 4.9, _paint("0f3040", 0.5, 0.3), kit.glow(c, 1.8))
	_ball(g, Vector3(0, 0.55, 0), Vector3(0.72, 0.95, 0.5), shell)
	for k in 5: # tail, link by link
		_ball(g, Vector3(0, -0.35 - k * 0.32, 0.02 * k), Vector3(0.6 - k * 0.06, 0.26, 0.42 - k * 0.03), light if k % 2 else shell)
	for k in 5:
		var a := (k - 2) * 0.5
		_ball(g.translated_local(Vector3(0, -1.85, 0.05)) * Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO), Vector3(0, -0.34, 0), Vector3(0.18, 0.38, 0.07), light)
	for s in [-1.0, 1.0]:
		_line(g, [Vector3(s * 0.5, 0.9, 0), Vector3(s * 1.25, 0.75, 0.1), Vector3(s * 1.6, 1.3, 0.1)], 0.15, shell)
		var claw := g.translated_local(Vector3(s * 1.65, 1.45, 0.12)) * Transform3D(Basis(Vector3.BACK, -s * 0.15), Vector3.ZERO)
		_ball(claw, Vector3(0, 0.28, 0), Vector3(0.44, 0.5, 0.26), shell)
		_ball(claw, Vector3(s * 0.22, 0.85, 0), Vector3(0.2, 0.55, 0.17), shell)
		_ball(claw, Vector3(-s * 0.26, 0.78, 0), Vector3(0.13, 0.42, 0.13), light)
		for k in 4:
			var y := 0.35 - k * 0.25
			_line(g, [Vector3(s * 0.5, y, 0), Vector3(s * 1.35, y + 0.22, 0.12), Vector3(s * 1.85, y - 0.42, 0.0)], 0.06, light)
		_line(g, [Vector3(s * 0.2, 1.4, 0.1), Vector3(s * 0.55, 2.1, 0.2), Vector3(s * 1.35, 2.35, 0.2)], 0.03, kit.glow(c, 2.4), Kit.GLOW)
		_ball(g, Vector3(s * 0.26, 1.42, 0.25), Vector3.ONE * 0.12, kit.glow(Color("fff0c0"), 3.0), Kit.GLOW)
	for b in [[-2.4, 6.6, 0.16], [2.3, 7.0, 0.22], [-2.2, 9.9, 0.2], [2.55, 10.0, 0.13], [1.9, 6.4, 0.11]]:
		kit.put(M.torus(b[2] * 0.8, b[2]), kit.glow(Color("a0e8ff"), 1.8), f.translated_local(Vector3(b[0], b[1], 1.12)) * Transform3D(FLAT, Vector3.ZERO), Kit.GLOW)
