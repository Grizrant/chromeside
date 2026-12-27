extends Node3D
## The stage show in the Velvet Circuit: three dancers and a singer in a routine of eight parts, eight beats each.
## Its middle is on the stage floor; +z points at the audience.

const M = preload("res://scripts/mesh_lib.gd")
const Person = preload("res://scripts/character.gd")
## Beats per second, the tempo of the club music in audio.gd.
const TEMPO := 2.0
const PARTS := 8
const LONG := 8.0
const DANCERS := ["revue_a", "revue_c", "revue_b"]
const SINGER := "revue_d"
## Where the singer's round step stands, and how high it is.
const STEP := Vector3(0, 0.8, -1.55)
## For each part, where the left, the middle and the right one stand.
const MARKS := [
	[Vector2(-3.0, 0.5), Vector2(0, 0.9), Vector2(3.0, 0.5)],
	[Vector2(-3.0, 0.5), Vector2(0, 0.9), Vector2(3.0, 0.5)],
	[Vector2(-2.2, 0.1), Vector2(0, 1.1), Vector2(2.2, 0.1)],
	[Vector2(-2.4, -0.3), Vector2(0, 1.3), Vector2(2.4, 0.6)],
	[Vector2(-1.7, 0.7), Vector2(0, 0.7), Vector2(1.7, 0.7)],
	[Vector2(-3.6, 0.3), Vector2(0, 1.0), Vector2(3.6, 0.3)],
	[Vector2(-2.1, 0.9), Vector2(0, 0.2), Vector2(2.1, 0.9)],
	[Vector2(-1.9, 0.8), Vector2(0, 0.8), Vector2(1.9, 0.8)],
]
## In this part they change places: each moves one to the right, and the last goes round behind the others.
const CHANGE := 3
## For each part: the clip, and its speed so that it falls on the beat.
const STEPS := [["Dance (groove)", 1.0], ["Dance (party bounce)", 1.0], ["Dance (groove)", 1.0], ["Dance (groove)", 1.0],
	["High knees", 0.7], ["Dance (party bounce)", 1.0], ["Dance (groove)", 1.0], ["Dance (party bounce)", 1.0]]
const HUES := ["ff3d6a", "8d5bff", "ffb04a", "ff4ac8", "ffd070", "35d8f2", "c83cff", "ffe0b0"]

var beat := 0.0
## Where the music is, in beats from the start of its loop of 16, set from outside. Below zero: no music.
var music := -1.0
var dancers: Array = [] # from left to right
var singer: Node3D
var part := -1
var _heard := -1.0
var _thanks := 0.0
var _star: Node3D # who takes the bow
var _beams: Array = []
var _washes: Array = []
var _hands := {}

func build(lamps: Array, haze: Material) -> void:
	for i in DANCERS.size():
		var p := Person.new()
		add_child(p)
		p.setup(DANCERS[i], Color.WHITE, Color("ffd070"))
		p.position = Vector3(MARKS[0][i].x, 0, MARKS[0][i].y)
		dancers.append(p)
		_hands[p] = {"Left": null, "Right": null}
	singer = Person.new()
	add_child(singer)
	singer.setup(SINGER, Color.WHITE, Color("ffd070"))
	singer.position = STEP
	singer.act("Talk with gestures", 0.8)
	var mic := Node3D.new()
	var steel := M.pbr(Color("c8c8d0"), 0.2, 0.9)
	add_child(mic)
	mic.position = STEP + Vector3(-0.12, 0, 0.55)
	M.add(mic, M.cylinder(0.2, 0.24, 0.04, 20), steel, Vector3(0, 0.02, 0))
	M.add(mic, M.cylinder(0.022, 0.022, 2.35, 8), steel, Vector3(0, 1.18, 0))
	M.add(mic, M.sphere(0.075), M.pbr(Color("2a2a30"), 0.4, 0.6), Vector3(0, 2.4, -0.03))
	for at in lamps: # one beam for each dancer
		var beam := SpotLight3D.new()
		beam.spot_range = 11.0
		beam.spot_angle = 15.0
		beam.spot_attenuation = 0.6
		beam.light_energy = 1.5
		beam.shadow_enabled = _beams.is_empty()
		add_child(beam)
		beam.position = at
		var cone := M.add(self, M.cylinder(0.08, 1.15, 1.0), haze, at, false)
		_beams.append({"light": beam, "cone": cone, "aim": Vector3.ZERO})
	for s in [-1.0, 1.0]:
		var wash := OmniLight3D.new()
		wash.omni_range = 9.0
		add_child(wash)
		wash.position = Vector3(s * 3.6, 3.6, 1.8)
		_washes.append(wash)

## The dancer in the middle takes a bow for the player.
func thank() -> void:
	_thanks = 2.6
	_star = dancers[1]
	_star.act("")

func update(dt: float) -> void:
	beat += dt * TEMPO
	if music >= 0.0 and music != _heard: # drift towards the music without a jump
		_heard = music
		beat += wrapf(music - fposmod(beat, 16.0), -8.0, 8.0) * minf(1.0, dt * 2.0)
	var now := fposmod(beat, PARTS * LONG)
	var at := now / LONG
	var q := fmod(now, LONG)
	if int(at) != part:
		part = int(at)
		if part == CHANGE:
			dancers.push_front(dancers.pop_back())
		for i in dancers.size():
			dancers[i].go(to_global(Vector3(MARKS[part][i].x, 0, MARKS[part][i].y)))
	_thanks = maxf(0.0, _thanks - dt)
	for i in dancers.size():
		_dance(dancers[i], i, q, dt)
	singer.rotation.y = 0.22 * sin(beat * PI / 4.0)
	singer.reach(Vector3(-0.12, singer.height() * 0.76, 0.5))
	singer.animate(dt, 0.0)
	_light(dt)

func _dance(p: Node3D, i: int, q: float, dt: float) -> void:
	p.face(p.global_position + global_basis.z * 5.0)
	if p == _star and _thanks > 0.0:
		p.hurry()
		_move_hands(p, [null, null], dt)
		if p.doing() != "Bow" and _thanks > 0.4:
			p.act("Bow")
		p.walk_on(dt)
		p.animate(dt, 0.0)
		return
	var speed: float = p.walk_on(dt, 1.9)
	var bowing: bool = part == PARTS - 1 and q >= 4.0
	if bowing:
		if p.doing() != "Bow" and q < 5.0:
			p.act("Bow", 1.2)
	elif speed == 0.0:
		p.act(STEPS[part][0], STEPS[part][1], 0.3)
		p.in_time(beat / TEMPO * STEPS[part][1])
	if part == 2 or part == 6: # a full turn, one after the other, then all together
		var start: float = [0.0, 1.0, 2.0][i] + 1.0 if q < 5.0 else 5.5
		var t := clampf((q - start) / 2.0, 0.0, 1.0)
		if t > 0.0 and t < 1.0:
			p.rotation.y = TAU * smoothstep(0.0, 1.0, t)
	_move_hands(p, [null, null] if bowing or speed > 0.0 else _arms(p, i, q), dt)
	p.animate(dt, speed)

## Where the hands go: left and right, or null to leave them to the clip.
func _arms(p: Node3D, i: int, q: float) -> Array:
	var h: float = p.height()
	var up := func(x: float) -> Vector3: return Vector3(x, h * 1.16, 0.15)
	var out := func(x: float) -> Vector3: return Vector3(x, h * 0.83, 0.2)
	match part:
		1: # up and out, passed along the line
			var high := fposmod(q - i * 0.5, 4.0) < 2.0
			return [up.call(0.75) if high else out.call(1.2), up.call(-0.75) if high else out.call(-1.2)]
		2, 6: # arms open for the turn
			return [out.call(1.2), out.call(-1.2)]
		4: # hands on the waist for the kick line
			return [Vector3(0.42, h * 0.6, 0.12), Vector3(-0.42, h * 0.6, 0.12)]
		5: # both arms sway overhead
			var x := 0.6 * sin(beat * PI / 2.0)
			return [up.call(0.35 + x), up.call(-0.35 + x)]
		7:
			return [up.call(0.8), up.call(-0.8)]
	return [null, null]

func _move_hands(p: Node3D, to: Array, dt: float) -> void:
	for n in 2:
		var side: String = ["Left", "Right"][n]
		var had = _hands[p][side]
		if to[n] == null:
			_hands[p][side] = null
			p.reach(null, side)
		else:
			_hands[p][side] = to[n] if had == null else had.lerp(to[n], 1.0 - exp(-dt * 9.0))
			p.reach(_hands[p][side], side)

func _light(dt: float) -> void:
	var c := Color(HUES[part])
	for i in _beams.size():
		var b: Dictionary = _beams[i]
		var on: Node3D = dancers[i % dancers.size()]
		b.aim = b.aim.lerp(on.position, 1.0 - exp(-dt * 5.0))
		var from: Vector3 = b.light.position
		b.light.look_at(to_global(b.aim + Vector3(0, 1.4, 0)), Vector3.UP)
		b.light.light_color = b.light.light_color.lerp(c.lerp(Color.WHITE, 0.55), 1.0 - exp(-dt * 3.0))
		var y: Vector3 = (from - b.aim).normalized()
		var x := y.cross(Vector3.FORWARD).normalized()
		var long: float = from.distance_to(b.aim)
		b.cone.transform = Transform3D(Basis(x, y * long, x.cross(y)), (from + b.aim) * 0.5)
	for i in _washes.size():
		var other := Color(HUES[(part + 1 + i * 2) % HUES.size()])
		_washes[i].light_color = _washes[i].light_color.lerp(other, 1.0 - exp(-dt * 2.0))
		_washes[i].light_energy = 0.8 + 0.4 * exp(-fmod(beat, 1.0) * 4.0)
