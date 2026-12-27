extends RefCounted
## A few people standing together and talking: they gather, greet, take turns, laugh and say goodbye.

const GAP := 1.75

var people: Array = []
var done := false
var _endless := false
var _step := "gather"
var _t := 0.0
var _turns := 0
var _speaker := 0
var _hands := false

## Endless groups are found already talking and never part.
func _init(who: Array, middle: Vector3, endless := false) -> void:
	people = who
	_endless = endless
	_turns = 99999 if endless else randi_range(2, 4)
	_speaker = randi() % who.size()
	_hands = who.size() == 2 and randf() < 0.6
	var first: Vector3 = who[0].position - middle
	var start := atan2(first.x, first.z)
	for i in who.size():
		var a := start + TAU * i / who.size()
		var spot := middle + Vector3(sin(a), 0, cos(a)) * GAP * (0.5 if who.size() == 2 else 0.62)
		who[i].act("")
		who[i].face(middle)
		if endless:
			who[i].position = spot
			who[i].rotation.y = a + PI
		else:
			who[i].go(spot)
	if endless:
		_next()
		_t = randf_range(0.5, 3.0)
	else:
		_t = 3.0
	_watch()

## animated is false for a group nobody can see properly; it then only keeps time.
func update(dt: float) -> void:
	_t -= dt
	match _step:
		"gather":
			if _t <= 0.0 or people.all(func(p): return p.arrived()):
				_greet()
		"shake":
			shake(people[0], people[1], _t)
			if _t <= 0.0:
				release(people[0], people[1])
				_next()
		_:
			if _t <= 0.0:
				_next()
	for p in people:
		p.animate(dt, p.walk_on(dt))

func _greet() -> void:
	if _hands:
		_step = "shake"
		_t = 2.0
		for p in people:
			p.act("Handshake")
	else:
		_step = "wave"
		_t = 1.5
		for p in people:
			p.act("Wave")

func _next() -> void:
	if _step == "bye":
		done = true
		for p in people:
			p.rest()
		return
	if _step == "talk" and randf() < 0.35:
		_step = "laugh"
		_t = randf_range(1.6, 2.6)
		for p in people:
			p.act("Laugh")
		return
	if _turns <= 0:
		_step = "bye"
		_t = 1.4
		for p in people:
			p.act("Wave")
		return
	_turns -= 1
	_step = "talk"
	_t = randf_range(2.2, 4.5)
	_speaker = (_speaker + randi_range(1, maxi(1, people.size() - 1))) % people.size()
	for i in people.size():
		if i == _speaker:
			people[i].act(["Talk with gestures", "Talk with gestures", "Talk", "Point"].pick_random())
		else:
			people[i].act("Look around" if _endless and randf() < 0.1 else "")
	_watch()

func _watch() -> void:
	for i in people.size():
		people[i].watch(people[_speaker] if i != _speaker else people[(i + 1) % people.size()])

## Brings two right hands together and pumps them. `left` is the time left, so that they let go before the end.
static func shake(a: Node3D, b: Node3D, left: float) -> void:
	if left < 0.45:
		release(a, b)
		return
	var middle := (a.global_position + b.global_position) * 0.5
	middle.y += minf(a.height(), b.height()) * 0.58 + sin(left * 13.0) * 0.06 * smoothstep(0.45, 0.8, left)
	var way := (b.global_position - a.global_position).normalized()
	a.reach(a.to_local(middle - way * 0.03))
	b.reach(b.to_local(middle + way * 0.03))

static func release(a: Node3D, b: Node3D) -> void:
	a.reach(null)
	b.reach(null)
