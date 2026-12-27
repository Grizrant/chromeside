extends RefCounted
## Vending machines for food and for drinks: where they stand and what they look like. What they sell is in venues.gd.
## They are built after everything else and without the city's dice, so nothing else moves because of them.

const M := preload("res://scripts/mesh_lib.gd")
const Kit := preload("res://scripts/city_kit.gd")
const Districts := preload("res://scripts/districts.gd")

const WIDE := 1.45
const DEEP := 0.95
const HIGH := 2.9
## Pairs by the doors of each district, besides the pair at every venue.
const PAIRS := 3
## How far apart two pairs stand at least.
const APART := 26.0
## The kerb is 15.5 m from the middle of a block. Beyond this the front of a machine would crowd it.
const ROOM := 14.6
## Where the goods come out, and where the buttons are, seen from the machine.
const SLOT := Vector3(-0.14, 0.82, 0.5)
const KEYS := Vector3(0.52, 1.72, 0.5)
const LOOKS := {
	"food": {"body": "7a2a22", "light": "ffb04a", "words": ["HOT BITES", "SNACKS", "EAT NOW"]},
	"drink": {"body": "1f4a5c", "light": "3fd8f0", "words": ["COLD DRINKS", "SODA", "DRINK UP"]},
}

var city
var kit: Kit
var _n := 0

func _init(of) -> void:
	city = of
	kit = of.kit

func build() -> void:
	for key in city.PLACES: # against the front wall, to the right of the entrance
		var d: Vector3 = city.door(key)
		_pair(Transform3D(Basis(), d + Vector3(8.35, 0, -3.3)))
	var contacts: Array = load("res://scripts/venues.gd").NPCS # not at the top: venues.gd needs city.gd first
	for id in Districts.LIST:
		var free := []
		for door in city.doors.values():
			if Districts.of(door.pos) == id:
				for along in [2.95, -2.95, 5.85, -5.85]:
					var f := Transform3D(Basis(Vector3.UP, atan2(door.out.x, door.out.z)), door.pos - door.out * 1.02).translated_local(Vector3(along, 0, DEEP * 0.5))
					if _fits(f, contacts):
						free.append(f)
		for k in PAIRS: # each time the spot that is furthest from the machines there are
			var best := APART
			var spot = null
			for f in free:
				var far := INF
				for v in city.vendors:
					far = minf(far, v.pos.distance_to(f.origin))
				if far > best:
					best = far
					spot = f
			if spot != null:
				_pair(spot)

## A wall behind both machines, and in front a clear stretch of pavement with nothing else to do on it.
func _fits(f: Transform3D, contacts: Array) -> bool:
	var stand := f * Vector3(0, 0, 1.6)
	var box := _box(f, WIDE * 2.0)
	for list in [city.solids, city.kit.blockers]:
		for b in list:
			if b.intersects(box.grow(0.02)):
				return false
	for x in [-WIDE, WIDE]:
		var wall: Vector3 = f * Vector3(x, 1.0, -DEEP * 0.5 - 0.35)
		if not city.solids.any(func(b): return b.has_point(wall)):
			return false
		var edge: Vector3 = f * Vector3(x, 0, DEEP * 0.5)
		if maxf(absf(edge.x - roundf(edge.x / 40.0) * 40.0), absf(edge.z - roundf(edge.z / 40.0) * 40.0)) > ROOM and not Districts.shut(edge.x, edge.z):
			return false
		for z in [1.0, 1.9, 2.8]:
			var p: Vector3 = f * Vector3(x, 0, DEEP * 0.5 + z)
			for list in [city.solids, city.kit.blockers]:
				for b in list:
					if b.grow(0.72).has_point(Vector3(p.x, b.position.y + 0.1, p.z)):
						return false
	if city.doors.values().any(func(d): return d.pos.distance_to(stand) < 2.7):
		return false
	if city.PLACES.keys().any(func(k): return city.door(k).distance_to(stand) < 6.0):
		return false
	if contacts.any(func(c): return Vector2(c.x - stand.x, c.z - stand.z).length() < 7.0):
		return false
	if city.hangouts.any(func(h): return h.pos.distance_to(stand) < 4.0):
		return false
	for id in Districts.LIST:
		if Districts.metro(id).distance_to(stand) < 5.0 or Districts.LIST[id].has("sight") and Districts.sight(id).distance_to(stand) < 5.0:
			return false
	return true

func _box(f: Transform3D, wide: float) -> AABB:
	return f * AABB(Vector3(-wide * 0.5, 0, -DEEP * 0.5), Vector3(wide, HIGH, DEEP))

## `f` stands on the ground between the two machines and looks out at the customer.
func _pair(f: Transform3D) -> void:
	for s in [-1.0, 1.0]:
		var kind := "food" if (s < 0.0) == (_n % 2 == 0) else "drink"
		var at := f.translated_local(Vector3(s * (WIDE * 0.5 + 0.02), 0.2, 0))
		_machine(at, kind)
		city.vendors.append({"kind": kind, "at": at, "pos": Vector3(at.origin.x, 0, at.origin.z) + at.basis.z * (DEEP * 0.5 + 0.85)})
	city.solids.append(_box(f, WIDE * 2.0 + 0.04))
	city._light(f * Vector3(0, 1.9, DEEP * 0.5 + 0.9), Color("ffe2c0"), 0.9, 4.5, 0.6)
	_n += 1

func _machine(f: Transform3D, kind: String) -> void:
	var look: Dictionary = LOOKS[kind]
	var light := Color(look.light)
	var body := kit.worn(Color(look.body), 0.45, 0.35, 0.22)
	var face := f.translated_local(Vector3(0, 0, DEEP * 0.5))
	kit.put(M.rounded_box(WIDE, HIGH, DEEP - 0.06, 0.08, 0.05), body, f.translated_local(Vector3(0, 0, -0.03)), Kit.STRUCTURE)
	# the lit sign on top
	kit.box(Vector3(WIDE - 0.12, 0.42, 0.05), kit.dark, face.translated_local(Vector3(0, 2.6, -0.04)))
	for yy in [2.4, 2.8]:
		kit.box(Vector3(WIDE - 0.12, 0.03, 0.05), kit.glow(light, 2.4), face.translated_local(Vector3(0, yy, -0.02)), Kit.GLOW)
	var word: String = look.words[(_n * 2 + _n / 3) % look.words.size()]
	kit.text(word, minf(0.3, 1.9 / word.length()), kit.glow(light, 2.6), face.translated_local(Vector3(0, 2.6, 0.0)), Kit.GLOW, 0.03)
	# the window: a dim back wall, shelves with goods, and a frame
	var pane := face.translated_local(Vector3(-0.16, 1.68, 0))
	kit.box(Vector3(1.0, 1.32, 0.03), kit.glow(light.lerp(Color.WHITE, 0.25), 0.4), pane.translated_local(Vector3(0, 0, -0.06)), Kit.GLOW)
	for e in [[Vector3(1.08, 0.05, 0.12), Vector3(0, 0.68, 0)], [Vector3(1.08, 0.05, 0.12), Vector3(0, -0.68, 0)], [Vector3(0.05, 1.4, 0.12), Vector3(-0.52, 0, 0)], [Vector3(0.05, 1.4, 0.12), Vector3(0.52, 0, 0)]]:
		kit.box(e[0], kit.steel, pane.translated_local(e[1]))
	for row in 4:
		kit.box(Vector3(1.0, 0.025, 0.11), kit.steel, pane.translated_local(Vector3(0, -0.6 + row * 0.33, 0.0)), Kit.LITTER)
		for k in 5:
			var c: Color = Color(["d83a3a", "f0b030", "30b0a0", "e8e2d4", "7a50d0", "e86a2a", "3a80d8"][(row * 3 + k + _n) % 7])
			var spot := pane.translated_local(Vector3((k - 2) * 0.19, -0.585 + row * 0.33, 0.0))
			if kind == "drink":
				kit.put(M.cylinder(0.055, 0.055, 0.2, 10), kit.worn(c, 0.3, 0.4, 0.0), spot.translated_local(Vector3(0, 0.1, 0)), Kit.LITTER)
			else:
				kit.box(Vector3(0.15, 0.2, 0.06), kit.worn(c, 0.4, 0.1, 0.0), spot.translated_local(Vector3(0, 0.1, 0)), Kit.LITTER)
				kit.box(Vector3(0.1, 0.07, 0.065), kit.worn(Color("f4ead0"), 0.6, 0.0, 0.0), spot.translated_local(Vector3(0, 0.11, 0)), Kit.LITTER)
	# buttons, a small screen and the reader for payment
	kit.box(Vector3(0.24, 0.9, 0.05), kit.dark, face.translated_local(Vector3(0.52, 1.75, -0.02)))
	kit.box(Vector3(0.17, 0.12, 0.02), kit.glow(Color("60ffa0"), 1.2), face.translated_local(Vector3(0.52, 2.08, 0.01)), Kit.GLOW)
	for row in 4:
		for k in 3:
			kit.box(Vector3(0.04, 0.045, 0.03), kit.paper, face.translated_local(Vector3(0.46 + k * 0.06, 1.88 - row * 0.075, 0.01)), Kit.LITTER)
	kit.box(Vector3(0.13, 0.05, 0.03), kit.glow(light, 2.0), face.translated_local(Vector3(0.52, 1.44, 0.01)), Kit.GLOW)
	# where it comes out
	kit.box(Vector3(0.86, 0.36, 0.05), kit.steel, face.translated_local(Vector3(-0.16, 0.66, -0.02)))
	kit.box(Vector3(0.74, 0.24, 0.03), kit.plastic, face.translated_local(Vector3(-0.16, 0.65, 0.01)))
	kit.box(Vector3(0.74, 0.025, 0.05), kit.glow(light, 1.4), face.translated_local(Vector3(-0.16, 0.79, 0.01)), Kit.GLOW)
	kit.box(Vector3(WIDE - 0.1, 0.12, 0.04), kit.dark, face.translated_local(Vector3(0, 0.12, -0.03)))
