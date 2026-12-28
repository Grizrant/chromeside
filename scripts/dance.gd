extends RefCounted
## Builds dance clips fitted to one skeleton, on the beat of the club music. Feet stay where they are put down: the legs are
## worked out from the feet and the hips, the arms from the hands.
##
## A dance is a function from the time in beats to a pose: x is to the left, y up, z ahead. Feet and hips are in leg lengths, the hips
## and feet from where they are when standing, hands in arm lengths from the shoulders, turns in radians.

const KEYS := 8 # for each beat
const TEMPO := 2.0 # beats a second, as in audio.gd
## How many beats each dance takes before it repeats.
const MOVES := {"Groove": 4, "Step touch": 4, "Hands up": 4, "Twist": 4, "Slow sway": 4, "Grapevine": 8, "Kicks": 4, "Spin steps": 2, "Point and roll": 8}
## What people do on a dance floor, one after the other.
const FLOOR := ["Groove", "Step touch", "Hands up", "Twist", "Point and roll"]

## Counts the beats of the music without jumps. A bar is 4 beats, a move lasts 8, and the music repeats after 16.
class Beat:
	var beat := 0.0
	var _heard := -1.0

	## music: where the music is, in beats from its start, or below zero when there is none.
	func step(dt: float, music: float) -> void:
		beat += dt * TEMPO
		if music >= 0.0 and music != _heard: # drift towards the music
			_heard = music
			beat += wrapf(music - fposmod(beat, 16.0), -8.0, 8.0) * minf(1.0, dt * 2.0)

var _sk: Skeleton3D
var _rest := {}
var _pose := {}
var _leg := 1.0
var _arm := 1.0

## base supplies the pose of everything the dance does not drive, such as fingers.
static func build(skeleton: Skeleton3D, base: Animation, move: String) -> Animation:
	return new()._build(skeleton, base, move)

func _build(skeleton: Skeleton3D, base: Animation, move: String) -> Animation:
	_sk = skeleton
	for i in _sk.get_bone_count():
		_rest[_sk.get_bone_name(i)] = _sk.get_bone_global_rest(i)
	_leg = _span("LeftUpLeg", "LeftLeg").length() + _span("LeftLeg", "LeftFoot").length()
	_arm = _span("LeftArm", "LeftForeArm").length() + _span("LeftForeArm", "LeftHand").length()
	var beats: int = MOVES[move]
	var out := Animation.new()
	out.length = beats / TEMPO
	out.loop_mode = Animation.LOOP_LINEAR
	var turns := {}
	var hips_at := -1
	for t in base.get_track_count():
		var path := base.track_get_path(t)
		var bone := String(path.get_concatenated_subnames())
		var kind := base.track_get_type(t)
		if not _rest.has(bone) or kind not in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D]:
			continue
		var n := out.add_track(kind)
		out.track_set_path(n, path)
		if kind == Animation.TYPE_ROTATION_3D:
			turns[bone] = n
			_pose[bone] = base.rotation_track_interpolate(t, 0.0)
		elif bone == "Hips":
			hips_at = n
		else:
			out.position_track_insert_key(n, 0.0, base.position_track_interpolate(t, 0.0))
	var driven := {}
	var keys := beats * KEYS
	for k in keys + 1:
		var p := {"hips": Vector3(0, -0.04, 0), "hip_turn": Vector3.ZERO, "chest": Vector3.ZERO, "head": Vector3.ZERO,
			"Left": {"foot": Vector3(0.02, 0, 0), "yaw": 0.15, "heel": 0.0, "hand": Vector3(0.18, -0.62, 0.42), "roll": 0.0},
			"Right": {"foot": Vector3(-0.02, 0, 0), "yaw": -0.15, "heel": 0.0, "hand": Vector3(-0.18, -0.62, 0.42), "roll": 0.0}}
		call("_" + move.to_lower().replace(" ", "_"), float(k % keys) / KEYS, p)
		var pose := _solve(p)
		for bone in pose.turns:
			if turns.has(bone):
				driven[bone] = true
				out.rotation_track_insert_key(turns[bone], float(k) / KEYS / TEMPO, pose.turns[bone])
		out.position_track_insert_key(hips_at, float(k) / KEYS / TEMPO, pose.hips)
	for bone in turns:
		if not driven.has(bone):
			out.rotation_track_insert_key(turns[bone], 0.0, _pose[bone])
	return out

# ---------- the moves ----------
## 1 on the beat, 0 halfway to the next: knees give on the beat.
static func _dip(t: float) -> float:
	return pow(0.5 + 0.5 * cos(TAU * t), 1.3)

## From 0 to 1 between two moments, soft at both ends.
static func _go(t: float, from: float, to: float) -> float:
	return smoothstep(from, to, t)

## A foot that travels: up in the middle of the step.
static func _lift(t: float, from: float, to: float) -> float:
	return sin(PI * clampf((t - from) / (to - from), 0.0, 1.0))

## Weight from side to side, hips and shoulders against each other, arms loose and bent.
func _groove(t: float, p: Dictionary) -> void:
	var over := sin(PI * (t + 0.25)) # 1 with the weight on the left
	over = signf(over) * pow(absf(over), 0.7)
	p.hips = Vector3(0.1 * over, -0.055 - 0.055 * _dip(t), 0.02)
	p.hip_turn = Vector3(0.04, -0.16 * over, 0.11 * over)
	p.chest = Vector3(0.08 + 0.07 * _dip(t - 0.1), 0.24 * over, -0.09 * over)
	p.head = Vector3(0.1 * _dip(t - 0.12), 0.1 * over, 0.07 * over)
	for side in ["Left", "Right"]:
		var s := 1.0 if side == "Left" else -1.0
		p[side].foot = Vector3(0.09 * s, 0, 0.02 * s)
		p[side].heel = 0.55 * maxf(0.0, -over * s)
		var beat := sin(PI * (t - 0.12) + (0.0 if side == "Left" else PI))
		p[side].hand = Vector3((0.3 - 0.1 * beat) * s, -0.42 + 0.17 * beat, 0.5 + 0.08 * beat)
		p[side].roll = 0.4

## A step to the side, the other foot closes, and back again. The hands meet when the foot does.
func _step_touch(t: float, p: Dictionary) -> void:
	const WIDE := 0.23
	var at := -WIDE + 2.0 * WIDE * (_go(t, 0.0, 0.85) - _go(t, 2.0, 2.85))
	var way := sin(PI * 0.5 * (t + 0.05)) # the way they are going
	p.hips = Vector3(at, -0.05 - 0.05 * _dip(t), 0)
	p.hip_turn = Vector3(0.03, -0.1 * way, -0.07 * way)
	p.chest = Vector3(0.07 + 0.05 * _dip(t - 0.1), 0.2 * way, 0.07 * way)
	p.head = Vector3(0.08 * _dip(t - 0.1), 0.16 * way, 0.0)
	var left := -WIDE + 2.0 * WIDE * (_go(t, 0.0, 0.6) - _go(t, 3.0, 3.6))
	var right := -WIDE + 2.0 * WIDE * (_go(t, 1.0, 1.6) - _go(t, 2.0, 2.6))
	p.Left.foot = Vector3(left + 0.01, 0.09 * (_lift(t, 0.0, 0.6) + _lift(t, 3.0, 3.6)), 0.03 * _go(t, 3.0, 3.6) * (1.0 - _go(t, 3.7, 4.0)))
	p.Right.foot = Vector3(right - 0.01, 0.09 * (_lift(t, 1.0, 1.6) + _lift(t, 2.0, 2.6)), 0.03 * _go(t, 1.0, 1.6) * (1.0 - _go(t, 1.7, 2.0)))
	p.Left.heel = 0.5 * _go(t, 3.3, 3.6) + 0.5 * (1.0 - _go(t, 0.0, 0.2)) * float(t < 1.0)
	p.Right.heel = 0.5 * _go(t, 1.3, 1.6) * (1.0 - _go(t, 2.0, 2.2))
	var shut := maxf(_near(t, 1.55, 0.6), _near(t, 3.55, 0.6))
	for side in ["Left", "Right"]:
		var s := 1.0 if side == "Left" else -1.0
		var open := Vector3((0.52 + 0.1 * way * s) * s, -0.38 - 0.06 * way * s, 0.42)
		p[side].hand = open.lerp(Vector3(-0.19 * s, -0.22, 0.62), shut * 0.92)
		p[side].roll = 0.5 + 0.9 * shut

static func _near(t: float, at: float, wide: float) -> float:
	return smoothstep(1.0, 0.0, absf(wrapf(t - at, -2.0, 2.0)) / wide)

## Bouncing with the arms in the air, swaying from side to side.
func _hands_up(t: float, p: Dictionary) -> void:
	var over := sin(PI * 0.5 * (t + 0.5))
	p.hips = Vector3(0.09 * over, -0.02 - 0.08 * _dip(t), 0)
	p.hip_turn = Vector3(0.0, 0.08 * over, 0.08 * over)
	p.chest = Vector3(0.02 + 0.06 * _dip(t - 0.1), 0.12 * over, -0.13 * over)
	p.head = Vector3(-0.08 + 0.14 * _dip(t - 0.1), 0.1 * over, -0.08 * over)
	for side in ["Left", "Right"]:
		var s := 1.0 if side == "Left" else -1.0
		p[side].foot = Vector3(0.1 * s, 0, 0)
		p[side].heel = 0.45 * (1.0 - _dip(t)) * (0.6 + 0.4 * maxf(0.0, -over * s))
		p[side].hand = Vector3(0.3 * s - 0.22 * sin(PI * 0.5 * (t + 0.35)), 0.72 - 0.12 * _dip(t - 0.08) + 0.06 * over * s, 0.24)
		p[side].roll = 0.2

## Feet and hips turn one way, shoulders and arms the other, down for two beats and up for two.
func _twist(t: float, p: Dictionary) -> void:
	var turn := sin(PI * (t + 0.5))
	var low := 0.5 - 0.5 * cos(PI * 0.5 * t)
	p.hips = Vector3(0.05 * turn, -0.07 - 0.12 * low - 0.02 * _dip(t), -0.03 * low)
	p.hip_turn = Vector3(0.1 * low, 0.42 * turn, 0.05 * turn)
	p.chest = Vector3(0.12 + 0.14 * low, -0.3 * turn, -0.05 * turn)
	p.head = Vector3(-0.1 * low, 0.1 * turn, 0)
	for side in ["Left", "Right"]:
		var s := 1.0 if side == "Left" else -1.0
		p[side].foot = Vector3(0.05 * s, 0, -0.05 * turn * s)
		p[side].yaw = 0.1 * s + 0.62 * turn
		p[side].heel = 0.32 + 0.18 * turn * s
		p[side].hand = Vector3((0.34 + 0.05 * turn * s) * s - 0.18 * turn, -0.4 + 0.05 * turn * s, 0.48 + 0.24 * turn * s)
		p[side].roll = 0.4

## Small steps in place for two who hold each other's hands.
func _slow_sway(t: float, p: Dictionary) -> void:
	var over := sin(PI * 0.5 * (t + 0.3))
	p.hips = Vector3(0.1 * over, -0.03 - 0.025 * _dip(t * 0.5), 0)
	p.hip_turn = Vector3(0, -0.07 * over, 0.07 * over)
	p.chest = Vector3(0.03, 0.1 * over, -0.05 * over)
	p.head = Vector3(0.05, 0.05 * over, 0.08 * over)
	p.Left.foot = Vector3(0.05, 0.05 * _lift(t, 2.2, 3.0), 0)
	p.Right.foot = Vector3(-0.05, 0.05 * _lift(t, 0.2, 1.0), 0)
	p.Left.heel = 0.3 * _lift(t, 1.9, 3.2)
	p.Right.heel = 0.3 * (_lift(t, 0.0, 1.2))

## To the side, behind, to the side and touch; then the same back.
func _grapevine(t: float, p: Dictionary) -> void:
	var back := t >= 4.0
	var u := fmod(t, 4.0)
	var m := -1.0 if back else 1.0 # the way back is the mirror image
	const WIDE := 0.42
	var at := WIDE * m * (-1.0 + 2.0 * _go(u, 0.0, 2.9))
	p.hips = Vector3(at, -0.05 - 0.04 * _dip(t), 0)
	var cross := _go(u, 0.8, 1.3) * (1.0 - _go(u, 1.8, 2.3))
	p.hip_turn = Vector3(0.03, m * 0.3 * cross, 0)
	p.chest = Vector3(0.04, -m * 0.12 * cross, 0.05 * m * sin(PI * u * 0.5))
	p.head = Vector3(0, m * 0.25 * (1.0 - _go(u, 2.6, 3.4)) * _go(u, 0.0, 0.5), 0)
	var lead: String = "Right" if back else "Left"
	var trail: String = "Left" if back else "Right"
	# where each foot is, seen in the way they go
	var a := -WIDE + 0.1 + WIDE * (_go(u, 0.0, 0.6) + _go(u, 2.0, 2.6))
	var b := -WIDE - 0.02 + 1.0 * WIDE * _go(u, 1.0, 1.6) + 1.0 * WIDE * _go(u, 3.0, 3.6)
	a -= 0.08
	p[lead].foot = Vector3(m * a, 0.08 * (_lift(u, 0.0, 0.6) + _lift(u, 2.0, 2.6)), 0)
	var behind := _go(u, 1.0, 1.6) * (1.0 - _go(u, 3.0, 3.6)) # the foot stays there while the hips turn back
	p[trail].foot = Vector3(m * (b + 0.12 * behind), 0.08 * (_lift(u, 1.0, 1.6) + _lift(u, 3.0, 3.6)), -0.2 * behind)
	p[trail].heel = 0.5 * maxf(behind, _go(u, 3.3, 3.6))
	p[lead].heel = 0.5 * (1.0 - _go(u, 0.0, 0.25)) if u < 1.0 else 0.0
	for side in ["Left", "Right"]:
		var s := 1.0 if side == "Left" else -1.0
		var clap := _go(u, 2.9, 3.4) * (1.0 - _go(u, 3.7, 4.0))
		p[side].hand = Vector3(0.78 * s, -0.06 + 0.1 * sin(PI * u * 0.5) * s * m, 0.3).lerp(Vector3(-0.19 * s, -0.1, 0.62), clap * 0.92)
		p[side].roll = 1.4 * clap

## Knee up, a kick, down again, and the other leg.
func _kicks(t: float, p: Dictionary) -> void:
	var u := fmod(t, 2.0)
	var side: String = "Left" if t < 2.0 else "Right"
	var s := 1.0 if side == "Left" else -1.0
	var up := _go(u, 0.05, 0.75) * (1.0 - _go(u, 1.35, 1.95))
	var out := _go(u, 0.7, 1.05) * (1.0 - _go(u, 1.15, 1.5))
	p.hips = Vector3(-0.1 * s * up, -0.02 - 0.05 * _dip(t) * (1.0 - up * 0.7), 0)
	p.hip_turn = Vector3(-0.08 * up, 0.0, -0.05 * s * up)
	p.chest = Vector3(0.02 - 0.03 * up, 0, 0.03 * s * up)
	p[side].foot = Vector3(-0.03 * s * up, 0.5 * up + 0.02 * out, 0.12 * up + 0.52 * out)
	p[side].heel = 0.5 * up + 0.35 * out
	for arm in ["Left", "Right"]:
		var a := 1.0 if arm == "Left" else -1.0
		p[arm].hand = Vector3(0.62 * a, -0.2, 0.28)

## Quick small steps on the balls of the feet, for turning round.
func _spin_steps(t: float, p: Dictionary) -> void:
	p.hips = Vector3(0.02 * sin(TAU * t), 0.0, 0)
	p.chest = Vector3(-0.03, 0, 0)
	for side in ["Left", "Right"]:
		var s := 1.0 if side == "Left" else -1.0
		p[side].foot = Vector3(-0.03 * s, 0.07 * maxf(0.0, sin(TAU * t) * s), 0.03 * s)
		p[side].heel = 0.45
		p[side].hand = Vector3(0.3 * s, -0.3, 0.5)

## Four beats of pointing up and across to one side, then four of rolling the arms the other way.
func _point_and_roll(t: float, p: Dictionary) -> void:
	var over := sin(PI * (t + 0.25))
	p.hips = Vector3(0.09 * over, -0.06 - 0.05 * _dip(t), 0)
	p.hip_turn = Vector3(0.04, -0.12 * over, 0.1 * over)
	var rolls := _go(t, 3.7, 4.3) * (1.0 - _go(t, 7.6, 8.0))
	var up := 0.5 - 0.5 * cos(PI * t) # high on every second beat
	p.chest = Vector3(0.08 + 0.08 * rolls, lerpf(0.3 * (up - 0.4), 0.14 * over, rolls), -0.07 * over)
	p.head = Vector3(lerpf(-0.12 * up, 0.12, rolls) + 0.06 * _dip(t), lerpf(-0.25 * up, 0.1 * over, rolls), 0)
	for side in ["Left", "Right"]:
		var s := 1.0 if side == "Left" else -1.0
		p[side].foot = Vector3(0.09 * s, 0, 0.02 * s)
		p[side].heel = 0.45 * maxf(0.0, -over * s)
		var turn := TAU * t * 1.0 + (0.0 if side == "Left" else PI)
		var rolling := Vector3(0.02 * s, -0.3 + 0.13 * sin(turn), 0.6 + 0.13 * cos(turn))
		var pointing: Vector3
		if side == "Right": # from the left hip up to the right
			pointing = Vector3(0.15, -0.66, 0.42).lerp(Vector3(-0.58, 0.62, 0.36), up)
		else:
			pointing = Vector3(0.36, -0.52, 0.26)
		p[side].hand = pointing.lerp(rolling, rolls)
		p[side].roll = 0.4 + 0.8 * rolls

# ---------- from a pose to bones ----------
func _span(a: String, b: String) -> Vector3:
	return _rest[b].origin - _rest[a].origin

static func _turned(by: Vector3) -> Basis: # nod, turn to the left, tilt
	return Basis(Vector3.UP, by.y) * Basis(Vector3.RIGHT, by.x) * Basis(Vector3.BACK, by.z)

func _solve(p: Dictionary) -> Dictionary:
	var hips: Vector3 = _rest["Hips"].origin + p.hips * _leg
	var off := {"Hips": _turned(p.hip_turn)} # how each bone is turned from its rest
	var at := {"Hips": hips}
	# the back bends evenly from the hips to the shoulders
	var chest := _turned(p.chest)
	var from := Quaternion(off.Hips)
	var last := "Hips"
	for b in [["Spine", 0.3], ["Spine1", 0.65], ["Spine2", 1.0]]:
		at[b[0]] = at[last] + off[last] * _span(last, b[0])
		off[b[0]] = Basis(from.slerp(Quaternion(chest), b[1]))
		last = b[0]
	var look := _turned(p.head) * Basis(Quaternion.IDENTITY.slerp(Quaternion(chest), 0.35))
	off["Neck"] = Basis(Quaternion(chest).slerp(Quaternion(look), 0.5))
	off["Head"] = look
	for side in ["Left", "Right"]:
		_legs(side, p[side], at.Hips, off)
		_arms(side, p[side], at.Spine2, off)
	var turns := {}
	for b in off:
		var bone := _sk.find_bone(b)
		var parent := _sk.get_bone_parent(bone)
		var above := Basis.IDENTITY
		if parent >= 0:
			above = _global(_sk.get_bone_name(parent), off)
		turns[b] = (above.orthonormalized().inverse() * (off[b] * _rest[b].basis).orthonormalized()).get_rotation_quaternion()
	return {"turns": turns, "hips": hips}

func _global(bone: String, off: Dictionary) -> Basis:
	if off.has(bone):
		return off[bone] * _rest[bone].basis
	var i := _sk.find_bone(bone)
	var parent := _sk.get_bone_parent(i)
	var own := Basis(_pose[bone]) if _pose.has(bone) else _sk.get_bone_rest(i).basis
	return (_global(_sk.get_bone_name(parent), off) if parent >= 0 else Basis.IDENTITY) * own

static func _aim(from: Vector3, to: Vector3) -> Basis:
	return Basis(Quaternion(from.normalized(), to.normalized()))

## The two directions of a bent limb: `pole` is where the joint in the middle points.
static func _bent(to: Vector3, a: float, b: float, pole: Vector3) -> Array:
	var d := clampf(to.length(), absf(a - b) + 0.01, (a + b) * 0.998)
	var dir := to.normalized()
	var side := (pole - dir * pole.dot(dir)).normalized()
	var bend := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var first := dir * cos(bend) + side * sin(bend)
	return [first, (dir * d - first * a).normalized()]

func _legs(side: String, f: Dictionary, hips: Vector3, off: Dictionary) -> void:
	var up := side + "UpLeg"
	var hip: Vector3 = hips + off.Hips * _span("Hips", up)
	var foot := Basis(Vector3.UP, f.yaw) * Basis(Vector3.RIGHT, f.heel)
	var ball := _span(side + "Foot", side + "ToeBase")
	# the ball of the foot is what stands; the heel comes up around it
	var stands: Vector3 = _rest[side + "ToeBase"].origin + f.foot * _leg
	var ankle := stands - foot * ball
	var ahead := Basis(Vector3.UP, f.yaw * 0.8) * Vector3.BACK
	var bones := _bent(ankle - hip, _span(up, side + "Leg").length(), _span(side + "Leg", side + "Foot").length(), ahead)
	off[up] = _aim(_span(up, side + "Leg"), bones[0]) * Basis(Vector3.UP, f.yaw * 0.4)
	off[up] = _aim(off[up] * _span(up, side + "Leg"), bones[0]) * off[up]
	off[side + "Leg"] = _aim(_span(side + "Leg", side + "Foot"), bones[1]) * Basis(Vector3.UP, f.yaw * 0.6)
	off[side + "Leg"] = _aim(off[side + "Leg"] * _span(side + "Leg", side + "Foot"), bones[1]) * off[side + "Leg"]
	off[side + "Foot"] = foot
	# toes stay flat on the floor, unless the foot is in the air
	off[side + "ToeBase"] = Basis(Vector3.UP, f.yaw) * Basis(Vector3.RIGHT, f.heel * smoothstep(0.02, 0.12, f.foot.y))

func _arms(side: String, f: Dictionary, spine: Vector3, off: Dictionary) -> void:
	var s := 1.0 if side == "Left" else -1.0
	var chest: Basis = off.Spine2
	var arm := side + "Arm"
	# shoulders come up with the hands
	var high := smoothstep(0.0, 0.9, f.hand.y)
	off[side + "Shoulder"] = chest * Basis(Vector3.BACK, s * 0.32 * high)
	var joint: Vector3 = spine + chest * _span("Spine2", side + "Shoulder") + off[side + "Shoulder"] * _span(side + "Shoulder", arm)
	var middle: Vector3 = spine + chest * ((_span("Spine2", "LeftArm") + _span("Spine2", "RightArm")) * 0.5)
	var own := Vector3(s * absf(_span("Spine2", arm).x), 0, 0)
	var hand: Vector3 = middle + chest * (own + f.hand * _arm)
	var pole := chest * Vector3(s * lerpf(0.55, 0.9, high), lerpf(-1.0, -0.1, high), lerpf(-0.45, -0.2, high))
	var bones := _bent(hand - joint, _span(arm, side + "ForeArm").length(), _span(side + "ForeArm", side + "Hand").length(), pole)
	off[arm] = _aim(chest * _span(arm, side + "ForeArm"), bones[0]) * chest
	off[side + "ForeArm"] = _aim(off[arm] * _span(side + "ForeArm", side + "Hand"), bones[1]) * off[arm]
	off[side + "Hand"] = Basis(bones[1].normalized(), s * -f.roll) * off[side + "ForeArm"]
