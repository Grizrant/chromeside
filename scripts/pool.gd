extends Node3D
## The pool table in the loft: balls that roll, bump and drop, and a cue. Stands on the cloth, x along the table.
const M := preload("res://scripts/mesh_lib.gd")
const HALF := Vector2(2.02, 0.98) # the cloth, from the middle to the cushions
const R := 0.065
const POCKET := 0.15
const HUES := ["e0b030", "2a4ab0", "c83a2a", "5a2a7a", "e0702a", "1a6a3a", "7a2020", "151515"]
const CUE_LONG := 2.7

var balls: Array = [] # {node, at, v, down}. The first one is white.
var cue := Node3D.new()

func _ready() -> void:
	for k in HUES.size() + 1:
		var skin := M.pbr(Color("f4f0e8") if k == 0 else Color(HUES[k - 1]), 0.1, 0.0)
		balls.append({"node": M.add(self, M.sphere(R), skin, Vector3.ZERO), "at": Vector2.ZERO, "v": Vector2.ZERO, "down": false})
	add_child(cue) # points along -z, with its tip at its own origin
	for part in [[0.014, 0.018, 1.5, 0.75, "d8b070"], [0.018, 0.026, 1.2, 2.1, "3a1c14"], [0.0135, 0.0135, 0.03, 0.0, "3a80c0"]]:
		var stick := M.add(cue, M.cylinder(part[0], part[1], part[2], 10), M.pbr(Color(part[4]), 0.3, 0.0), Vector3(0, 0, part[3]))
		stick.rotation.x = PI / 2
	rack()

static func pockets() -> Array:
	var all := []
	for x in [-1.0, 0.0, 1.0]:
		for y in [-1.0, 1.0]:
			all.append(Vector2(x * HALF.x, y * HALF.y))
	return all

func rack() -> void:
	var spots := [Vector2(-1.15, 0.0)]
	for row in 4:
		for n in row + 1:
			if spots.size() < balls.size() and not (row == 3 and n in [1, 2]):
				spots.append(Vector2(0.9 + row * 0.118, (n - row * 0.5) * 0.136))
	for k in balls.size():
		balls[k].merge({"at": spots[k], "v": Vector2.ZERO, "down": false}, true)
	put_cue_away()
	_place()

## On the wall side of the cloth, where the game was left.
func put_cue_away() -> void:
	cue.position = Vector3(1.35, R * 0.2, 0.72)
	cue.rotation = Vector3(0, -PI / 2 + 0.12, 0)

func _place() -> void:
	for b in balls:
		b.node.visible = not b.down
		b.node.position = Vector3(b.at.x, 0, b.at.y)

func left() -> int:
	return balls.slice(1).filter(func(b): return not b.down).size()

func rolling() -> bool:
	return balls.any(func(b): return not b.down and b.v != Vector2.ZERO)

## The best shot from where the white ball lies: the way to hit it, and how hard. Balls that go into a pocket count most,
## and so does a player who can reach.
func aim() -> Dictionary:
	var white: Vector2 = balls[0].at
	var best := {"way": Vector2.RIGHT, "speed": 4.0}
	var most := -INF
	for b in balls.slice(1):
		if b.down:
			continue
		for p in pockets():
			var run: Vector2 = p - b.at
			var ghost: Vector2 = b.at - run.normalized() * R * 2.0
			var way: Vector2 = (ghost - white).normalized()
			var cut := way.dot(run.normalized())
			var score := cut * 2.0 - run.length() * 0.3 - white.distance_to(ghost) * 0.2 - back_off(way) * 1.4
			if cut < 0.35:
				score -= 4.0
			for o in balls.slice(1): # something in the way
				if o != b and not o.down and Geometry2D.get_closest_point_to_segment(o.at, white, ghost).distance_to(o.at) < R * 2.0:
					score -= 1.5
			if score > most:
				most = score
				best = {"way": way, "speed": clampf(2.0 + run.length() * 0.9 + white.distance_to(ghost) * 0.5, 2.4, 5.0)}
	return best

## How far behind the white ball somebody who stands beside the table is.
func back_off(way: Vector2) -> float:
	var white: Vector2 = balls[0].at
	var d := 0.0
	while absf(white.x - way.x * d) < 2.96 and absf(white.y - way.y * d) < 1.92:
		d += 0.05
	return d

var _break := false

## opening: the first shot, which sends the whole triangle apart. Balls that all touch need a push to do that here.
func strike(way: Vector2, speed: float, opening := false) -> void:
	_break = opening
	balls[0].v = way * speed

## Moves the balls on. Returns "hit" when two met, "drop" when one went down, or "".
func step(dt: float) -> String:
	var heard := ""
	var parts := maxi(1, ceili(dt / 0.004))
	for i in parts:
		var h := dt / parts
		for b in balls:
			if b.down or b.v == Vector2.ZERO:
				continue
			b.at += b.v * h
			b.v = b.v.move_toward(Vector2.ZERO, (0.75 + b.v.length() * 0.35) * h)
			for p in pockets():
				if b.at.distance_to(p) < POCKET:
					b.down = true
					b.v = Vector2.ZERO
					heard = "drop"
			for axis in 2:
				if absf(b.at[axis]) > HALF[axis] - R and not b.down:
					b.at[axis] = signf(b.at[axis]) * (HALF[axis] - R)
					b.v[axis] *= -0.72
		for a in balls.size():
			for c in range(a + 1, balls.size()):
				var one: Dictionary = balls[a]
				var two: Dictionary = balls[c]
				if one.down or two.down:
					continue
				var gap: Vector2 = two.at - one.at
				if gap.length() >= R * 2.0 or gap == Vector2.ZERO:
					continue
				var n := gap.normalized()
				var push := (R * 2.0 - gap.length()) * 0.5
				one.at -= n * push
				two.at += n * push
				var closing: float = (one.v - two.v).dot(n)
				if closing > 0.0:
					one.v -= n * closing * 0.96
					two.v += n * closing * 0.96
					if _break:
						_break = false
						for b in balls.slice(1):
							b.v += (b.at - Vector2(0.8, 0.0)).normalized().rotated(randf_range(-0.6, 0.6)) * randf_range(1.0, 3.4)
					if closing > 0.2 and heard == "":
						heard = "hit"
	if not rolling() and balls[0].down: # the white one comes back to its spot
		balls[0].down = false
		balls[0].at = Vector2(-1.15, 0.0)
		for b in balls.slice(1):
			if not b.down and b.at.distance_to(balls[0].at) < R * 2.2:
				balls[0].at.y += R * 2.5
	_place()
	return heard
