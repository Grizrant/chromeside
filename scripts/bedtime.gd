extends RefCounted
## Moves somebody into bed, through the night and out again. The way is a set of curves for the hips, back, hands and feet,
## fitted to the bed and to the body; arms and legs follow by inverse kinematics, so that feet stand on the floor and hands
## push off from the mattress, whatever the bed.
##
## Everything is measured in the metres of the skeleton, from where the hips lie at night: x towards the edge that people
## get in by, y up from the mattress, z towards the feet. Angles are in degrees. At rest a body faces z and its left is x.

## Seconds at which the parts of each way are reached, at a pace of 1.
const SAT := 1.25
const IN := 5.9
const OUT_SAT := 4.3
const OUT := 5.5
const PACE := 1.2

var way := "in" # in, back, side, out
var t := 0.0
## How far the cover is drawn up, how much of the arms is under it and how much of a breath is taken in (0 to 1).
var cover := 0.0
var tucked := 0.0
var loft := 0.0 # how much higher than usual the cover lies, so that hands rest on it
var breath := 0.0

var _sk: Skeleton3D
var _rest := {}
var _edge: float
var _floor: float
var _tracks := {}
var _delta := {}
var _at := {}
var _idle := {}
var _clock := 0.0
var _from := {} # what the night was like when a new position is taken up
var _now := {}
var _moved := 1.0

## edge: from the middle of the sleeper to the edge of the bed. deep: from the mattress down to the floor.
func _init(skeleton: Skeleton3D, idle: Animation, edge: float, deep: float) -> void:
	_sk = skeleton
	_edge = edge
	_floor = -deep
	for i in _sk.get_bone_count():
		_rest[_sk.get_bone_name(i)] = _sk.get_bone_global_rest(i)
	for i in idle.get_track_count():
		if idle.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			_idle[String(idle.track_get_path(i).get_concatenated_subnames())] = idle.rotation_track_interpolate(i, 0.0)
	_tracks = {"in": _way_in(), "out": _way_out()}

## The positions people sleep in, with the legs side by side, or one on the other.
const BACK := {
	"hips": Vector3(0, 0.115, 0), "turn": Vector3(0, -90, 0), "curl": Vector3(7, 0, 0), "head": Vector3(6, 10, 0),
	"foot_l": Vector3(0.045, 0.085, 0.87), "foot_r": Vector3(-0.045, 0.085, 0.875), "knee_l": Vector3(-0.07, 1, 0), "knee_r": Vector3(0.07, 1, 0),
	"point": Vector3(28, 28, 0),
	"hand_l": Vector3(0.3, 0.065, 0.0), "hand_r": Vector3(-0.02, 0.305, -0.17), "palm_l": Vector3(-0.2, -1, 0), "palm_r": Vector3(0, -1, 0.1),
	"cover": Vector3(-0.35, 0, 0), "elbow": Vector3.ZERO,
}
const SIDE := {
	"hips": Vector3(-0.12, 0.165, 0.0), "turn": Vector3(0, -90, 78), "curl": Vector3(20, 0, 0), "head": Vector3(14, 0, 0),
	"foot_l": Vector3(-0.02, 0.05, 0.69), "foot_r": Vector3(-0.01, 0.15, 0.67), "knee_l": Vector3(1, 0, 0), "knee_r": Vector3(1, -0.03, 0),
	"point": Vector3(25, 25, 0),
	"hand_l": Vector3(0.34, 0.17, -0.6), "hand_r": Vector3(0.26, 0.05, -0.3), "palm_l": Vector3(-0.1, -1, 0), "palm_r": Vector3(0, -1, 0),
	"elbow": Vector3(1, 0, 0), # the arm one lies on stays on the mattress
	"cover": Vector3(-0.32, 0, 0),
}

func _way_in() -> Dictionary:
	var e := _edge
	var f := _floor
	var s := SAT
	return {
		"hips": [[0.0, Vector3(e + 0.24, f + 0.955, 0)], [0.55, Vector3(e + 0.06, f + 0.84, 0)], [1.0, Vector3(e - 0.17, 0.13, 0)], [s, Vector3(e - 0.18, 0.115, 0)],
			[s + 0.3, Vector3(e - 0.18, 0.115, 0)], [s + 0.8, Vector3(e * 0.62, 0.14, 0)], [s + 1.3, Vector3(e * 0.12, 0.125, 0)], [s + 1.6, BACK.hips]],
		# which way the pelvis faces, how far it leans ahead, how far it rolls over
		"turn": [[0.0, Vector3(90, 0, 0)], [0.55, Vector3(90, 30, 0)], [0.95, Vector3(90, 26, 0)], [s + 0.15, Vector3(90, -4, 0)], [s + 0.35, Vector3(86, -10, 0)],
			[s + 0.85, Vector3(38, -26, 0)], [s + 1.35, Vector3(4, -16, 0)], [s + 1.9, Vector3(0, -2, 0)], [s + 2.3, Vector3(0, -4, 0)], [s + 3.4, BACK.turn]],
		# the back: bent forward, twisted
		"curl": [[0.0, Vector3(4, 0, 0)], [0.6, Vector3(16, 0, 0)], [s, Vector3(10, 0, 0)], [s + 0.8, Vector3(24, 6, 0)], [s + 1.4, Vector3(20, 0, 0)],
			[s + 1.95, Vector3(48, 0, 0)], [s + 2.3, Vector3(44, 0, 0)], [s + 2.9, Vector3(34, 0, 0)], [s + 3.5, BACK.curl]],
		# the head: nod, turn
		"head": [[0.0, Vector3(4, 0, 0)], [0.6, Vector3(-8, 0, 0)], [s, Vector3(4, 0, 0)], [s + 0.5, Vector3(6, -25, 0)], [s + 1.2, Vector3(6, 0, 0)],
			[s + 2.2, Vector3(-6, 0, 0)], [s + 2.9, Vector3(22, 0, 0)], [s + 3.5, Vector3(8, 0, 0)], [IN, BACK.head]],
		"foot_l": [[0.0, Vector3(e + 0.24, f + 0.1, -0.11)], [s + 0.35, Vector3(e + 0.24, f + 0.1, -0.11)], [s + 0.8, Vector3(e + 0.24, -0.02, 0.24)],
			[s + 1.1, Vector3(e * 0.7, 0.22, 0.46)], [s + 1.42, Vector3(0.18, 0.12, 0.48)], [s + 1.7, Vector3(0.09, 0.085, 0.5)], [s + 2.4, Vector3(0.065, 0.085, 0.77)], [s + 3.0, BACK.foot_l]],
		"foot_r": [[0.0, Vector3(e + 0.24, f + 0.1, 0.11)], [s + 0.28, Vector3(e + 0.24, f + 0.1, 0.11)], [s + 0.7, Vector3(e + 0.18, -0.02, 0.34)],
			[s + 1.0, Vector3(e * 0.58, 0.24, 0.5)], [s + 1.34, Vector3(0.03, 0.13, 0.5)], [s + 1.6, Vector3(-0.08, 0.085, 0.54)], [s + 2.2, Vector3(-0.065, 0.085, 0.8)], [s + 2.8, BACK.foot_r]],
		"knee_l": [[0.0, Vector3(1, 0.3, -0.1)], [s + 0.6, Vector3(0.6, 1, 0)], [s + 1.5, Vector3(0.1, 1, 0)], [s + 3.0, BACK.knee_l]],
		"knee_r": [[0.0, Vector3(1, 0.3, 0.1)], [s + 0.4, Vector3(0.6, 1, 0)], [s + 1.3, Vector3(0, 1, 0)], [s + 2.8, BACK.knee_r]],
		"point": [[0.0, Vector3.ZERO], [s + 0.3, Vector3.ZERO], [s + 0.9, Vector3(35, 35, 0)], [s + 1.6, Vector3(12, 12, 0)], [s + 3.0, BACK.point]],
		"hand_l": [[0.0, Vector3(e + 0.3, f + 0.8, -0.27)], [0.5, Vector3(e + 0.22, f + 0.75, -0.3)], [0.95, Vector3(e - 0.13, 0.04, -0.3)], [s + 0.45, Vector3(e - 0.14, 0.03, -0.3)],
			[s + 0.8, Vector3(e * 0.8, 0.1, -0.33)], [s + 1.1, Vector3(e * 0.4 + 0.15, 0.03, -0.24)], [s + 1.55, Vector3(0.29, 0.03, -0.14)],
			[s + 1.95, Vector3(0.18, 0.16, 0.4)], [s + 2.3, Vector3(0.17, 0.17, 0.46)], [s + 2.8, Vector3(0.17, 0.33, 0.05)], [s + 3.45, Vector3(0.14, 0.29, -0.3)], [s + 3.8, Vector3(0.14, 0.28, -0.3)], [s + 4.2, Vector3(0.28, 0.24, -0.12)], [IN - 0.1, BACK.hand_l]],
		"hand_r": [[0.0, Vector3(e + 0.3, f + 0.8, 0.27)], [0.5, Vector3(e + 0.22, f + 0.75, 0.3)], [0.95, Vector3(e - 0.13, 0.04, 0.3)], [s + 0.3, Vector3(e - 0.14, 0.03, 0.29)],
			[s + 0.7, Vector3(e * 0.4, 0.3, 0.14)], [s + 1.1, Vector3(-0.2, 0.05, -0.16)], [s + 1.55, Vector3(-0.29, 0.03, -0.14)],
			[s + 1.95, Vector3(-0.18, 0.16, 0.4)], [s + 2.3, Vector3(-0.17, 0.17, 0.46)], [s + 2.8, Vector3(-0.17, 0.33, 0.05)], [s + 3.45, Vector3(-0.14, 0.29, -0.3)], [s + 3.6, Vector3(-0.14, 0.28, -0.3)], [IN - 0.4, BACK.hand_r]],
		"palm_l": [[0.0, Vector3(0, -0.1, 1)], [0.9, Vector3(0, -1, 0)], [s + 3.6, Vector3(0, -1, 0)], [IN - 0.1, BACK.palm_l]],
		"palm_r": [[0.0, Vector3(0, -0.1, -1)], [0.9, Vector3(0, -1, 0)], [s + 3.4, Vector3(0, -1, 0)], [IN - 0.4, BACK.palm_r]],
		"cover": [[0.0, Vector3(0.5, 0, 0)], [s + 2.15, Vector3(0.5, 0, 0)], [s + 2.8, Vector3(0.08, 0, 0)], [s + 3.45, BACK.cover]],
	}

## Out of bed again, from lying on the back.
func _way_out() -> Dictionary:
	var e := _edge
	var f := _floor
	var o := OUT_SAT
	var up := Vector3(e + 0.24, f + 0.955, 0)
	return {
		"hips": [[0.0, BACK.hips], [2.6, BACK.hips], [3.0, Vector3(e * 0.15, 0.13, 0)], [3.5, Vector3(e * 0.65, 0.14, 0)], [3.95, Vector3(e - 0.18, 0.115, 0)], [o + 0.15, Vector3(e - 0.16, 0.115, 0)],
			[o + 0.55, Vector3(e + 0.03, minf(0.3, f + 0.88), 0)], [OUT, up]],
		"turn": [[0.0, BACK.turn], [0.2, BACK.turn], [1.1, Vector3(0, -12, 0)], [2.4, Vector3(0, -8, 0)], [2.8, Vector3(8, -16, 0)], [3.4, Vector3(45, -24, 0)], [3.95, Vector3(90, -6, 0)], [o, Vector3(90, 4, 0)],
			[o + 0.45, Vector3(90, 34, 0)], [OUT, Vector3(90, 0, 0)]],
		"curl": [[0.0, BACK.curl], [0.5, Vector3(34, 0, 0)], [1.1, Vector3(26, 0, 0)], [1.45, Vector3(16, 0, 0)], [1.9, Vector3(-9, 4, 0)], [2.25, Vector3(-9, -4, 0)], [2.7, Vector3(18, 0, 0)], [3.4, Vector3(22, 6, 0)], [o, Vector3(14, 0, 0)], [o + 0.45, Vector3(16, 0, 0)], [OUT, Vector3(3, 0, 0)]],
		"head": [[0.0, BACK.head], [0.4, Vector3(22, 0, 0)], [1.2, Vector3(12, 0, 0)], [1.85, Vector3(-16, 8, 0)], [2.2, Vector3(-14, -8, 0)], [2.7, Vector3(8, 0, 0)], [3.2, Vector3(4, 20, 0)], [o, Vector3(6, 0, 0)], [o + 0.45, Vector3(-10, 0, 0)], [OUT, Vector3(2, 0, 0)]],
		"foot_l": [[0.0, BACK.foot_l], [2.15, BACK.foot_l], [2.8, Vector3(0.18, 0.09, 0.5)], [3.12, Vector3(e * 0.7, 0.2, 0.42)], [3.45, Vector3(e + 0.2, 0.0, 0.16)], [3.85, Vector3(e + 0.24, f + 0.1, -0.11)], [OUT, Vector3(e + 0.24, f + 0.1, -0.11)]],
		"foot_r": [[0.0, BACK.foot_r], [2.15, BACK.foot_r], [2.8, Vector3(0.02, 0.1, 0.52)], [3.15, Vector3(e * 0.5, 0.22, 0.48)], [3.52, Vector3(e + 0.2, 0.0, 0.3)], [3.95, Vector3(e + 0.24, f + 0.1, 0.11)], [OUT, Vector3(e + 0.24, f + 0.1, 0.11)]],
		"knee_l": [[0.0, BACK.knee_l], [2.7, Vector3(0.1, 1, 0)], [3.4, Vector3(0.6, 1, 0)], [o + 0.2, Vector3(1, 0.3, -0.1)]],
		"knee_r": [[0.0, BACK.knee_r], [2.8, Vector3(0, 1, 0)], [3.6, Vector3(0.6, 1, 0)], [o + 0.2, Vector3(1, 0.3, 0.1)]],
		"point": [[0.0, BACK.point], [2.6, Vector3(10, 10, 0)], [3.2, Vector3(35, 35, 0)], [3.9, Vector3.ZERO]],
		"hand_l": [[0.0, BACK.hand_l], [0.35, Vector3(0.32, 0.05, -0.15)], [1.1, Vector3(0.3, 0.04, -0.13)], [1.5, Vector3(0.34, 0.45, 0.16)], [1.9, Vector3(0.4, 0.82, 0.02)], [2.25, Vector3(0.42, 0.8, -0.04)],
			[2.7, Vector3(0.32, 0.03, -0.14)], [3.0, Vector3(e * 0.4 + 0.15, 0.03, -0.26)], [3.5, Vector3(e * 0.85, 0.06, -0.33)], [3.95, Vector3(e - 0.13, 0.03, -0.29)], [o + 0.35, Vector3(e - 0.11, 0.05, -0.29)], [OUT, Vector3(e + 0.3, f + 0.8, -0.27)]],
		"hand_r": [[0.0, BACK.hand_r], [0.4, Vector3(-0.3, 0.05, -0.16)], [1.1, Vector3(-0.3, 0.04, -0.13)], [1.5, Vector3(-0.34, 0.45, 0.16)], [1.95, Vector3(-0.4, 0.8, 0.0)], [2.25, Vector3(-0.42, 0.82, -0.03)],
			[2.7, Vector3(-0.3, 0.03, -0.14)], [3.1, Vector3(-0.1, 0.04, 0.0)], [3.5, Vector3(e * 0.45, 0.15, 0.22)], [3.95, Vector3(e - 0.13, 0.03, 0.29)], [o + 0.35, Vector3(e - 0.11, 0.05, 0.29)], [OUT, Vector3(e + 0.3, f + 0.8, 0.27)]],
		"palm_l": [[0.0, BACK.palm_l], [0.35, Vector3(0, -1, 0)], [1.1, Vector3(0, -1, 0)], [1.7, Vector3(0.3, 0.2, 1)], [2.25, Vector3(0.3, 0.2, 1)], [2.6, Vector3(0, -1, 0)], [o + 0.35, Vector3(0, -1, 0)], [OUT, Vector3(0, -0.1, 1)]],
		"palm_r": [[0.0, BACK.palm_r], [0.35, Vector3(0, -1, 0)], [1.1, Vector3(0, -1, 0)], [1.7, Vector3(-0.3, 0.2, 1)], [2.25, Vector3(-0.3, 0.2, 1)], [2.6, Vector3(0, -1, 0)], [o + 0.35, Vector3(0, -1, 0)], [OUT, Vector3(0, -0.1, -1)]],
		"cover": [[0.0, BACK.cover], [0.3, BACK.cover], [1.1, Vector3(0.12, 0, 0)], [2.2, Vector3(0.14, 0, 0)], [2.8, Vector3(0.5, 0, 0)]],
	}

## Starts on a way. For the two positions of the night: turns over into it.
func take(to: String, at := 0.0) -> void:
	way = to
	t = at
	_from = _now.duplicate()
	_moved = 0.0 if to in ["back", "side"] and _from else 1.0

func done() -> bool:
	return t >= (IN if way == "in" else OUT) if way in ["in", "out"] else _moved >= 1.0

## Poses the skeleton for the next moment.
func step(dt: float) -> void:
	t += dt * PACE
	_clock += dt
	var p := {}
	if way in ["in", "out"]:
		for k in _tracks[way]:
			p[k] = _curve(_tracks[way][k], t)
	else:
		_moved = minf(1.0, _moved + dt / 1.5)
		var to: Dictionary = BACK if way == "back" else SIDE
		var far := absf((_from.get("turn", to.turn) as Vector3).z - to.turn.z) / 78.0 # 0 when there is nothing to turn over for
		for k in to:
			# the hips lead, then the back and the head; the knees are drawn up on the way
			var late: float = {"hips": 0.0, "turn": 0.0, "curl": 0.05, "foot_l": 0.05, "foot_r": 0.0, "head": 0.2}.get(k, 0.12)
			var u := smoothstep(late, late + 0.8, _moved)
			p[k] = (_from.get(k, to[k]) as Vector3).lerp(to[k], u)
			if k.begins_with("foot"):
				p[k] += Vector3(0, 0.02, -0.04) * sin(PI * u) * far
			elif k == "hips":
				p[k].y += 0.02 * sin(PI * u) * far
			elif k == "hand_r":
				p[k].y += 0.12 * sin(PI * u) * far
	_now = p
	cover = p.cover.x
	var over := clampf(-p.cover.x * 4.0, 0.0, 1.0) * (1.0 - tucked)
	for k in ["hand_l", "hand_r"]:
		p[k].y += loft * over
	tucked = move_toward(tucked, 1.0 if way == "side" else 0.0, dt * 1.6)
	breath = 0.5 - 0.5 * cos(_clock * 1.9)
	_pose(p)

## A smooth way through the keys that never swings past one.
static func _curve(keys: Array, at: float) -> Vector3:
	if at <= keys[0][0]:
		return keys[0][1]
	var i := 0
	while i < keys.size() - 1 and at > keys[i + 1][0]:
		i += 1
	if i == keys.size() - 1:
		return keys[i][1]
	var h: float = keys[i + 1][0] - keys[i][0]
	var u: float = (at - keys[i][0]) / h
	var out := Vector3.ZERO
	for c in 3:
		var a: float = keys[i][1][c]
		var b: float = keys[i + 1][1][c]
		out[c] = a * (2 * u * u * u - 3 * u * u + 1) + _slope(keys, i, c) * h * (u * u * u - 2 * u * u + u) \
			+ b * (3 * u * u - 2 * u * u * u) + _slope(keys, i + 1, c) * h * (u * u * u - u * u)
	return out

static func _slope(keys: Array, i: int, c: int) -> float:
	if i == 0 or i == keys.size() - 1:
		return 0.0
	var before: float = (keys[i][1][c] - keys[i - 1][1][c]) / (keys[i][0] - keys[i - 1][0])
	var after: float = (keys[i + 1][1][c] - keys[i][1][c]) / (keys[i + 1][0] - keys[i][0])
	return 0.0 if before * after <= 0.0 else 2.0 * before * after / (before + after)

# ---------- the body ----------
func _pose(p: Dictionary) -> void:
	_delta.clear()
	_at.clear()
	var turn: Vector3 = p.turn * (PI / 180.0)
	var curl: Vector3 = p.curl * (PI / 180.0)
	var head: Vector3 = p.head * (PI / 180.0)
	var hips := Basis(Vector3.BACK, -turn.z) * Basis(Vector3.UP, turn.x) * Basis(Vector3.RIGHT, turn.y)
	_delta["Hips"] = hips
	_at["Hips"] = p.hips
	var lift := (breath - 0.5) * 0.05 # the ribs rise with every breath, and the head stays where it is
	for b in [["Spine", 0.3, 0.0], ["Spine1", 0.65, 0.4], ["Spine2", 1.0, 1.0]]:
		_follow(b[0], hips * Basis(Vector3.UP, curl.y * b[1]) * Basis(Vector3.RIGHT, curl.x * b[1] - lift * b[2]))
	var chest: Basis = hips * Basis(Vector3.UP, curl.y) * Basis(Vector3.RIGHT, curl.x)
	_follow("Neck", chest * Basis(Vector3.UP, head.y * 0.45) * Basis(Vector3.RIGHT, head.x * 0.45))
	_follow("Head", chest * Basis(Vector3.UP, head.y) * Basis(Vector3.RIGHT, head.x))
	for side in ["Left", "Right"]:
		var k: String = "_l" if side == "Left" else "_r"
		_leg(side, p["foot" + k], p["knee" + k], deg_to_rad(p.point.x if side == "Left" else p.point.y))
		_arm(side, p["hand" + k], p["palm" + k], p.get("elbow", Vector3.ZERO).x if side == "Left" else 0.0)
	for i in _sk.get_bone_count():
		var b := _sk.get_bone_name(i)
		if _delta.has(b):
			var above := _sk.get_bone_parent(i)
			var turned: Basis = _delta[b] * (_rest[b] as Transform3D).basis
			if above >= 0:
				turned = _whole(_sk.get_bone_name(above)).inverse() * turned
			_sk.set_bone_pose_rotation(i, turned.get_rotation_quaternion())
		elif _idle.has(b):
			_sk.set_bone_pose_rotation(i, _idle[b])
	_sk.set_bone_pose_position(_sk.find_bone("Hips"), p.hips)

func _whole(bone: String) -> Basis:
	if _delta.has(bone):
		return (_delta[bone] * (_rest[bone] as Transform3D).basis).orthonormalized()
	return (_rest[bone] as Transform3D).basis.orthonormalized()

func _span(a: String, b: String) -> Vector3:
	return _rest[b].origin - _rest[a].origin

func _follow(bone: String, turn: Basis) -> void:
	var above := _sk.get_bone_name(_sk.get_bone_parent(_sk.find_bone(bone)))
	_at[bone] = _at[above] + _delta[above] * _span(above, bone)
	_delta[bone] = turn

static func _frame(along: Vector3, across: Vector3) -> Basis:
	var x := along.normalized()
	var y := (across - x * across.dot(x)).normalized()
	return Basis(x, y, x.cross(y))

## Where the middle joint goes: [direction of the first bone, of the second, axis they bend around].
static func _bend(to: Vector3, a: float, b: float, pole: Vector3) -> Array:
	var d := clampf(to.length(), absf(a - b) + 0.01, (a + b) * 0.997)
	var dir := to.normalized()
	var out := (pole - dir * pole.dot(dir)).normalized()
	var angle := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var first := dir * cos(angle) + out * sin(angle)
	return [first, (dir * d - first * a).normalized(), out.cross(dir).normalized()]

func _leg(side: String, ankle: Vector3, pole: Vector3, point: float) -> void:
	var up := side + "UpLeg"
	var knee := side + "Leg"
	var foot := side + "Foot"
	_follow(up, _delta["Hips"])
	var b := _bend(ankle - _at[up], _span(up, knee).length(), _span(knee, foot).length(), pole)
	_delta[up] = _frame(b[0], b[2]) * _frame(_span(up, knee), Vector3.RIGHT).inverse()
	_follow(knee, _frame(b[1], b[2]) * _frame(_span(knee, foot), Vector3.RIGHT).inverse())
	var level: Basis = _delta[knee]
	if ankle.y < _floor + 0.13: # standing on the floor, however the shin leans
		level = Basis(Vector3.UP, atan2(-b[2].z, b[2].x))
	_follow(foot, level * Basis(Vector3.RIGHT, point))
	_follow(side + "ToeBase", _delta[foot] * Basis(Vector3.RIGHT, -point * 0.3))

func _arm(side: String, palm_to: Vector3, faces: Vector3, flat_out: float) -> void:
	var out := 1.0 if side == "Left" else -1.0
	var up := side + "Arm"
	var fore := side + "ForeArm"
	var hand := side + "Hand"
	var chest: Basis = _delta["Spine2"]
	# a shoulder comes along when the hand goes far
	_follow(side + "Shoulder", chest)
	_at[up] = _at[side + "Shoulder"] + chest * _span(side + "Shoulder", up)
	var far: Vector3 = palm_to - _at[up]
	var pull := clampf((far.length() - 0.42) / 0.25, 0.0, 1.0) * 0.35
	var bone := chest * _span(side + "Shoulder", up)
	_delta[side + "Shoulder"] = Basis(Quaternion.IDENTITY.slerp(Quaternion(bone.normalized(), far.normalized()), pull)) * chest
	_follow(up, chest)
	var palm_rest := _palm_rest(side)
	var fingers := _span(hand, hand + "Middle1")
	var a := _span(up, fore).length()
	var c := _span(fore, hand).length()
	var pole: Vector3 = (chest * Vector3(out * 0.75, -0.25, -0.65)).lerp(Vector3(0.6, 0.0, 0.8), flat_out)
	var wrist := palm_to
	var b := []
	var turned: Basis
	for again in 3: # the palm arrives, not the wrist
		b = _bend(wrist - _at[up], a, c, pole)
		turned = _frame(b[1], faces) * _frame(fingers, palm_rest).inverse() if absf(b[1].dot(faces.normalized())) < 0.97 else turned
		# a wrist only bends so far
		var flat: Vector3 = b[1] - faces.normalized() * b[1].dot(faces.normalized())
		turned = _frame(b[1].lerp(flat.normalized(), 0.75), faces) * _frame(fingers, palm_rest).inverse()
		wrist = palm_to - turned * fingers
	var hinge := _span(up, fore).cross(_span(fore, hand))
	_delta[up] = _frame(b[0], b[2]) * _frame(_span(up, fore), hinge).inverse()
	var plain: Basis = _frame(b[1], b[2]) * _frame(_span(fore, hand), hinge).inverse()
	# half of the twist of the hand is in the forearm
	var q := (turned * plain.inverse()).get_rotation_quaternion()
	var twist := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(b[1]), q.w)
	_follow(fore, Basis(b[1], wrapf(twist, -PI, PI) * 0.5) * plain)
	_follow(hand, turned)

func _palm_rest(side: String) -> Vector3:
	var palm := _span(side + "Hand", side + "HandMiddle1").cross(_span(side + "HandPinky1", side + "HandIndex1")).normalized()
	return -palm if palm.y > 0.0 else palm
