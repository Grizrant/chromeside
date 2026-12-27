extends Node3D
## Flying cars and street crowd.

const M = preload("res://scripts/mesh_lib.gd")
const Person = preload("res://scripts/character.gd")
const Smalltalk = preload("res://scripts/smalltalk.gd")
const Venues = preload("res://scripts/venues.gd")
const City = preload("res://scripts/city.gd")
const Districts = preload("res://scripts/districts.gd")
const ROADS := [-140.0, -100.0, -60.0, -20.0, 20.0, 60.0, 100.0, 140.0]
## How likely a walker is to turn up in each district.
const BUSY := {"C": 0.9, "R": 1.0, "L": 0.95, "K": 0.6, "H": 0.55, "G": 0.35, "S": 0.4, "Q": 0.4}

var cars: Array = []
var crowd: Array = []
var groups: Array = [] # people who stay where they are and talk
var chats: Array = [] # walkers who have stopped to talk
var player: Node3D
## Hour of the day; some people only come out at night.
var hour := 22.0
var _city
var _spots: Array = [] # {pos, n, night, face, who}: groups that exist only while the player is near
var _look := 0.0

func build(hum: AudioStream, city) -> void:
	var trims := [Color("ff3d8b"), Color("35f2e0"), Color("ffc04d")]
	var paints := [Color("3a2f90"), Color("7a1f55"), Color("14606e"), Color("9aa0b8")]
	for i in 22:
		var g := Node3D.new()
		add_child(g)
		var c: Color = trims[i % 3]
		var paint := M.pbr(paints[i % 4], 0.22, 0.75, 0.0, 1.0)
		var hull := M.add(g, M.sphere(1.0), paint)
		hull.scale = Vector3(2.5, 0.52, 1.15)
		var deck := M.add(g, M.rounded_box(3.0, 0.3, 2.0, 0.7, 0.12), paint, Vector3(-0.2, -0.3, 0))
		deck.scale = Vector3(1, 1, 1)
		var cab := M.add(g, M.sphere(1.0), M.pbr(Color("101c30"), 0.03, 0.95, 0.0, 1.0), Vector3(0.35, 0.28, 0))
		cab.scale = Vector3(1.2, 0.55, 0.8)
		for s in [-1.0, 1.0]:
			M.add(g, M.torus(0.3, 0.55), paint, Vector3(-1.4, -0.22, s * 1.3))
			M.add(g, M.cylinder(0.3, 0.3, 0.04), M.neon(c, 3), Vector3(-1.4, -0.26, s * 1.3), false)
			M.add(g, M.sphere(0.11), M.neon(Color("fff4e0"), 6), Vector3(2.38, -0.02, s * 0.45), false)
		M.add(g, M.rounded_box(0.1, 0.12, 1.5, 0.04), M.neon(c, 5), Vector3(-2.47, -0.05, 0), false)
		var along_x := i % 2 == 0
		var lane: float = ROADS[2 + i % 4]
		var dir := 1.0 if i % 4 < 2 else -1.0
		var y := 15.0 + (i % 5) * 4.0
		if along_x:
			g.position = Vector3(randf_range(-100, 100), y, lane)
		else:
			g.position = Vector3(lane, y, randf_range(-100, 100))
			g.rotation.y = -PI / 2
		if dir < 0:
			g.rotation.y += PI
		var snd := AudioStreamPlayer3D.new()
		snd.stream = hum
		snd.unit_size = 6.0
		snd.max_distance = 55.0
		snd.volume_db = -14.0
		snd.pitch_scale = randf_range(0.8, 1.25)
		snd.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
		g.add_child(snd)
		if i < 8:
			snd.autoplay = true
			snd.play.call_deferred()
		_no_gi(g)
		cars.append({"node": g, "x": along_x, "v": dir * randf_range(10, 24)})
	for i in 34:
		var p := _someone(i)
		var road: float = ROADS[2 + i % 4] + (3.4 if i % 2 else -3.4)
		var along_x := i % 3 == 0
		var t := randf_range(-95, 95)
		while Districts.shut(t if along_x else road, road if along_x else t):
			t = randf_range(-95, 95)
		p.position = Vector3(t, 0, road) if along_x else Vector3(road, 0, t)
		var dir := 1.0 if randf() > 0.5 else -1.0
		p.rotation.y = dir * PI / 2 if along_x else (0.0 if dir > 0 else PI)
		_no_gi(p)
		crowd.append({"node": p, "x": along_x, "v": dir * randf_range(2.0, 4.0), "line": road, "tired": randf_range(0.0, 20.0), "busy": false})
	_gather(city)
	_city = city
	for h in city.hangouts:
		_spots.append(h.duplicate())
	for id in city.doors:
		_door_staff(city.doors[id])

func _someone(i: int) -> Person:
	var p := Person.new()
	add_child(p)
	p.setup(Person.CROWD[i % Person.CROWD.size()],
		[Color("4d46a0"), Color("8e3a6c"), Color("22707f"), Color("6e6a28"), Color("383c50"), Color("8a2c2c"), Color("a89c88")][i % 7],
		[Color("ff3d8b"), Color("35f2e0"), Color("8d7bff")][i % 3])
	return p

## Outside the bars and clubs of the red light district somebody big watches the door, and a few people wait.
func _door_staff(d: Dictionary) -> void:
	if Districts.of(d.pos) != "R" or not d.room in ["lounge", "bar", "karaoke", "revue"]:
		return
	var side: Vector3 = d.out.cross(Vector3.UP)
	_spots.append({"pos": d.pos + side * 1.9 - d.out * 0.2, "n": 1, "night": true, "face": atan2(d.out.x, d.out.z)})
	_spots.append({"pos": d.pos - side * 3.6 + d.out * 1.4, "n": 2, "night": true})

## Fills and empties the standing places around the player, one at a time.
func _people_spots() -> void:
	var from := player.position if player else Vector3.ZERO
	var night := hour >= 18.0 or hour < 5.0
	for s in _spots:
		var far: float = s.pos.distance_to(from)
		if s.has("who"):
			if far > 125.0 or (s.night and not night and far > 40.0):
				for p in s.who:
					p.queue_free()
				groups = groups.filter(func(g): return g != s.get("talk"))
				s.erase("who")
				s.erase("talk")
				return
		elif far < 95.0 and (night or not s.night) and not _city.blocked(s.pos.x, s.pos.z, 0.6 if s.n == 1 else 1.5):
			s.who = []
			for j in s.n:
				var p := _someone(int(absf(s.pos.x) + absf(s.pos.z)) + j * 3)
				_no_gi(p)
				s.who.append(p)
			if s.n == 1:
				s.who[0].position = s.pos
				s.who[0].rotation.y = s.face
				s.who[0].scale = Vector3.ONE * 1.08
				s.who[0].act("Look around")
			else:
				s.talk = Smalltalk.new(s.who, s.pos, true)
				groups.append(s.talk)
			return

## Puts a walker who was left behind on a street near the player, out of sight in the haze.
func _bring_back(c: Dictionary) -> void:
	var from := player.position
	for i in 12:
		var along_x := randf() < 0.5
		var mid := from.z if along_x else from.x
		var near := ROADS.filter(func(r): return absf(r - mid) < 62.0)
		if near.is_empty():
			continue
		var line: float = near.pick_random() + (3.4 if randf() < 0.5 else -3.4)
		var t := (from.x if along_x else from.z) + randf_range(-78.0, 78.0)
		var at := Vector3(t, 0, line) if along_x else Vector3(line, 0, t)
		if Districts.shut(at.x, at.z) or absf(t) > 176.0 or at.distance_to(from) < 48.0 or randf() > BUSY[Districts.of(at)]:
			continue
		c.x = along_x
		c.line = line
		c.node.position = at
		return

## Small groups talking near the venues, clear of doors and walls.
func _gather(city) -> void:
	var n := 0
	for k in ["noodle", "club", "home", "gym", "courier"]:
		var door := City.door(k)
		for i in 24:
			var a := TAU * i / 24.0
			var at := door + Vector3(sin(a), 0, cos(a)) * 6.5
			if city.blocked(at.x, at.z, 1.9) or not city.on_pavement(at):
				continue
			if city.doors.values().any(func(d): return d.pos.distance_to(at) < 4.0) or City.PLACES.keys().any(func(o): return City.door(o).distance_to(at) < 5.0):
				continue
			if Venues.NPCS.any(func(c): return absf(c.x - at.x) < 6.0 and absf(c.z - at.z) < 4.5): # they stroll about there
				continue
			if at.distance_to(City.door("home") + Vector3(0, 0, 6)) < 7.0: # where a new life starts
				continue
			var some := []
			for j in 2 + n % 2:
				some.append(_someone(n * 2 + j * 3 + 1))
				_no_gi(some[-1])
			groups.append(Smalltalk.new(some, at, true))
			n += 1
			break

func _no_gi(n: Node) -> void:
	if n is GeometryInstance3D:
		n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for c in n.get_children():
		_no_gi(c)

func update(dt: float) -> void:
	for c in cars:
		var n: Node3D = c.node
		var a := 0 if c.x else 2
		n.position[a] += c.v * dt
		var from := player.position if player else Vector3.ZERO
		if absf(n.position[a] - from[a]) > 130.0: # round again, over a road near the player
			n.position[a] = from[a] - signf(n.position[a] - from[a]) * 130.0
			var near := ROADS.filter(func(r): return absf(r - from[2 - a]) < 82.0)
			n.position[2 - a] = near.pick_random()
	for g in groups:
		g.update(dt)
	for g in chats:
		g.talk.update(dt)
		if g.talk.done:
			for c in g.who:
				c.busy = false
				c.tired = randf_range(25.0, 60.0)
	chats = chats.filter(func(g): return not g.talk.done)
	_look -= dt
	if _look <= 0.0:
		_look = 0.25
		_meet()
		_notice()
		_people_spots()
		if player and player.position.x < 500.0:
			for c in crowd:
				if not c.busy and c.node.position.distance_to(player.position) > 92.0:
					_bring_back(c)
	for c in crowd:
		if c.busy:
			continue
		var n: Node3D = c.node
		var a := 0 if c.x else 2
		c.tired -= dt
		n.position[a] += c.v * dt
		if absf(n.position[a]) > 178.0:
			c.v = -c.v
			n.position[a] = signf(n.position[a]) * 178.0
		var ahead: float = n.position[a] + signf(c.v) * 2.5
		if Districts.shut(ahead if c.x else c.line, c.line if c.x else ahead): # built over: turn off at the crossing, or back
			var road: float = ROADS.reduce(func(x, y): return x if absf(x - n.position[a]) < absf(y - n.position[a]) else y)
			c.x = not c.x
			var along: float = n.position[2 - a]
			c.line = road + (3.4 if n.position[a] > road else -3.4)
			c.v = absf(c.v) * (1.0 if along > roundf((along - 20.0) / 40.0) * 40.0 + 20.0 else -1.0)
			a = 2 - a
			var next: float = along + signf(c.v) * 12.0
			if Districts.shut(next if c.x else c.line, c.line if c.x else next):
				c.v = -c.v
		# keep to one side, so that people pass each other instead of walking through
		var b := 2 - a
		n.position[b] = move_toward(n.position[b], c.line + signf(c.v) * 0.55, dt * 0.8)
		var way := Vector3(signf(c.v), 0, 0) if c.x else Vector3(0, 0, signf(c.v))
		n.rotation.y = lerp_angle(n.rotation.y, atan2(way.x, way.z), 1.0 - exp(-dt * 6.0))
		n.animate(dt, absf(c.v))

## Two people coming towards each other now and then stop for a word. Only where the player might see it.
func _meet() -> void:
	if player == null or chats.size() >= 4:
		return
	for i in crowd.size():
		var a: Dictionary = crowd[i]
		if a.busy or a.tired > 0.0 or a.node.position.distance_to(player.position) > 60.0:
			continue
		for j in range(i + 1, crowd.size()):
			var b: Dictionary = crowd[j]
			if b.busy or b.tired > 0.0 or a.x != b.x or a.line != b.line or a.v * b.v > 0.0:
				continue
			var k := 0 if a.x else 2
			var gap: float = (b.node.position[k] - a.node.position[k]) * signf(a.v)
			if gap > 0.5 and gap < 3.5:
				a.busy = true
				b.busy = true
				chats.append({"who": [a, b], "talk": Smalltalk.new([a.node, b.node], (a.node.position + b.node.position) * 0.5)})
				return

## People glance at a player who comes close.
func _notice() -> void:
	for c in crowd:
		if not c.busy:
			var close: bool = player != null and c.node.position.distance_to(player.position) < 5.0
			c.node.watch(player if close else null)
