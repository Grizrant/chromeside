extends RefCounted
## Builds running clips fitted to one skeleton. Each foot is planted by inverse kinematics and moves back
## at exactly the clip's ground speed while it touches, so feet do not slide.
##
## Phase 0 is the left foot landing, phase 0.5 the right. Lengths are in leg lengths, angles in radians.

const KEYS := 40
## speed: ground speed in body heights per second. time: one full cycle (two steps) in seconds.
const JOG := {
	"speed": 1.9, "time": 0.72, "contact": 0.3, "land": 0.33, "hip": 0.93, "bob": 0.04,
	"lean": 0.08, "twist": 0.1, "arm": 0.42, "arm_back": 0.08, "elbow": 1.45, "land_pitch": -0.15, "push_pitch": 0.75,
	"swing": [[0.46, -0.52, -0.66], [0.58, -0.20, -0.62], [0.70, 0.14, -0.72], [0.82, 0.36, -0.84], [0.93, 0.37, -0.91]],
}
const RUN := {
	"speed": 2.88, "time": 0.64, "contact": 0.23, "land": 0.34, "hip": 0.935, "bob": 0.045,
	"lean": 0.13, "twist": 0.13, "arm": 0.62, "arm_back": 0.12, "elbow": 1.55, "land_pitch": -0.12, "push_pitch": 0.85,
	# where the ankle passes while the leg swings through: phase, forward, up (from the hip)
	"swing": [[0.38, -0.66, -0.58], [0.52, -0.26, -0.52], [0.66, 0.18, -0.64], [0.80, 0.46, -0.80], [0.92, 0.42, -0.90]],
}
const SPRINT := {
	"speed": 5.08, "time": 0.47, "contact": 0.175, "land": 0.35, "hip": 0.93, "bob": 0.04,
	"lean": 0.27, "twist": 0.17, "arm": 0.95, "arm_back": 0.16, "elbow": 1.6, "land_pitch": 0.1, "push_pitch": 1.0,
	"swing": [[0.32, -0.72, -0.46], [0.45, -0.30, -0.36], [0.58, 0.20, -0.44], [0.72, 0.58, -0.62], [0.88, 0.56, -0.84]],
}

var _sk: Skeleton3D
var _rest := {}
var _pose := {}

## base supplies the pose of everything the gait does not drive, such as fingers.
static func build(skeleton: Skeleton3D, base: Animation, g: Dictionary) -> Animation:
	return new()._build(skeleton, base, g)

func _build(skeleton: Skeleton3D, base: Animation, g: Dictionary) -> Animation:
	_sk = skeleton
	for i in _sk.get_bone_count():
		_rest[_sk.get_bone_name(i)] = _sk.get_bone_global_rest(i)
	var out := Animation.new()
	out.length = g.time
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
	for k in KEYS + 1:
		var at: float = g.time * k / KEYS
		var pose := _at(float(k % KEYS) / KEYS, g)
		for bone in turns:
			out.rotation_track_insert_key(turns[bone], at, pose.turns.get(bone, _pose[bone]))
		out.position_track_insert_key(hips_at, at, pose.hips)
	return out

func _span(a: String, b: String) -> Vector3:
	return _rest[b].origin - _rest[a].origin

## The whole pose at one moment, as local bone rotations plus the hip position.
func _at(phase: float, g: Dictionary) -> Dictionary:
	var leg := _span("LeftUpLeg", "LeftLeg").length() + _span("LeftLeg", "LeftFoot").length()
	var ankle: float = _rest["LeftFoot"].origin.y
	# lowest in the middle of each contact, highest in flight
	var bob: float = -g.bob * leg * 0.5 * cos(TAU * 2.0 * (phase - g.contact * 0.5))
	var joint_drop: float = _rest["Hips"].origin.y - _rest["LeftUpLeg"].origin.y
	# 1 in the middle of the left foot's contact, -1 in the right's: the weight moves over the planted foot
	# and the other hip dips a little
	var over := cos(TAU * (phase - g.contact * 0.5))
	var hips := Vector3(0.018 * leg * over, ankle + g.hip * leg + joint_drop + bob, _rest["Hips"].origin.z)
	var yaw: float = g.twist * cos(TAU * (phase - 0.03))
	var global := {}
	# the left hip leads when the left foot lands, and the shoulders turn the other way
	var pelvis := Basis(Vector3.UP, -yaw) * Basis(Vector3.BACK, 0.07 * over) * Basis(Vector3.RIGHT, g.lean * 0.5)
	global["Hips"] = pelvis * _rest["Hips"].basis
	var turn := {"Spine": [0.65, 0.2], "Spine1": [0.85, 0.7], "Spine2": [1.0, 1.1], "Neck": [0.6, 0.4], "Head": [0.2, 0.0]}
	for b in turn:
		global[b] = Basis(Vector3.UP, yaw * turn[b][1]) * Basis(Vector3.RIGHT, g.lean * turn[b][0]) * _rest[b].basis
	var chest := Basis(Vector3.UP, yaw * 1.1) * Basis(Vector3.RIGHT, g.lean)
	for side in ["Left", "Right"]:
		var p := phase if side == "Left" else fposmod(phase + 0.5, 1.0)
		_leg(side, p, g, leg, hips, pelvis, global)
		_arm(side, p, g, chest, global)
	var turns := {}
	for b in global:
		var parent := _sk.get_bone_parent(_sk.find_bone(b))
		var above: Basis = Basis.IDENTITY
		if parent >= 0:
			above = _global(_sk.get_bone_name(parent), global)
		turns[b] = (above.orthonormalized().inverse() * global[b].orthonormalized()).get_rotation_quaternion()
	return {"turns": turns, "hips": hips}

func _global(bone: String, global: Dictionary) -> Basis:
	if global.has(bone):
		return global[bone]
	var parent := _sk.get_bone_parent(_sk.find_bone(bone))
	var own := Basis(_pose[bone]) if _pose.has(bone) else _sk.get_bone_rest(_sk.find_bone(bone)).basis
	return (_global(_sk.get_bone_name(parent), global) if parent >= 0 else Basis.IDENTITY) * own

func _leg(side: String, p: float, g: Dictionary, leg: float, hips: Vector3, pelvis: Basis, global: Dictionary) -> void:
	var up := side + "UpLeg"
	var hip: Vector3 = hips + pelvis * _span("Hips", up)
	var foot := _foot(side, p, g, leg, hip)
	var to: Vector3 = foot.ankle - hip
	var a := _span(up, side + "Leg").length()
	var b := _span(side + "Leg", side + "Foot").length()
	var d := clampf(to.length(), absf(a - b) + 0.01, (a + b) * 0.998)
	var dir := to.normalized()
	# the knee bends forward
	var fore := (Vector3.BACK - dir * Vector3.BACK.dot(dir)).normalized()
	var bend := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var thigh := dir * cos(bend) + fore * sin(bend)
	var shin := (dir * d - thigh * a).normalized()
	global[up] = _aim(_span(up, side + "Leg"), thigh) * _rest[up].basis
	global[side + "Leg"] = _aim(_span(side + "Leg", side + "Foot"), shin) * _rest[side + "Leg"].basis
	global[side + "Foot"] = Basis(Vector3.RIGHT, foot.pitch) * _rest[side + "Foot"].basis
	global[side + "ToeBase"] = Basis(Vector3.RIGHT, foot.toe) * _rest[side + "ToeBase"].basis

func _aim(from: Vector3, to: Vector3) -> Basis:
	return Basis(Quaternion(from.normalized(), to.normalized()))

## Ankle position and foot angle. In contact the ball of the foot is fixed to the moving ground.
func _foot(side: String, p: float, g: Dictionary, leg: float, hip: Vector3) -> Dictionary:
	# runners land close to the middle, about half as wide as their hips
	var wide: float = _rest[side + "UpLeg"].origin.x
	var x := wide * 0.5
	var c: float = g.contact
	if p <= c:
		return _planted(side, p, g, leg, x, hip)
	# swing: a smooth curve from pushing off, through the keys, to landing
	var off := _planted(side, c, g, leg, x, hip)
	var on := _planted(side, 0.0, g, leg, x, hip)
	var e := 0.01
	var before := _planted(side, c - e, g, leg, x, hip)
	var after := _planted(side, e, g, leg, x, hip)
	var ts := [c]
	var ps := [off.ankle]
	for k in g.swing:
		ts.append(k[0])
		ps.append(Vector3(wide * 0.8, hip.y + k[2] * leg, hip.z + k[1] * leg))
	ts.append(1.0)
	ps.append(on.ankle)
	var vs := [(off.ankle - before.ankle) / e]
	for i in range(1, ts.size() - 1):
		vs.append((ps[i + 1] - ps[i - 1]) / (ts[i + 1] - ts[i - 1]))
	vs.append((after.ankle - on.ankle) / e)
	var i := 0
	while i < ts.size() - 2 and p > ts[i + 1]:
		i += 1
	var h: float = ts[i + 1] - ts[i]
	var u: float = (p - ts[i]) / h
	var at: Vector3 = ps[i] * (2 * u * u * u - 3 * u * u + 1) + vs[i] * h * (u * u * u - 2 * u * u + u) \
		+ ps[i + 1] * (3 * u * u - 2 * u * u * u) + vs[i + 1] * h * (u * u * u - u * u)
	# the toes trail after push-off, then lift for landing
	var s := (p - c) / (1.0 - c)
	var pitch: float = lerpf(lerpf(off.pitch, 1.2, sin(minf(s * 4.0, 1.0) * PI)), g.land_pitch, smoothstep(0.12, 0.8, s))
	return {"ankle": at, "pitch": pitch, "toe": pitch - 0.1 * sin(PI * s) - (off.pitch - 0.25) * (1.0 - smoothstep(0.0, 0.15, s))}

func _planted(side: String, p: float, g: Dictionary, leg: float, x: float, hip: Vector3) -> Dictionary:
	var u: float = p / g.contact
	# land, settle flat, then roll up onto the toes
	var pitch: float = lerpf(g.land_pitch, 0.0, smoothstep(0.0, 0.3, u)) + g.push_pitch * pow(clampf((u - 0.4) / 0.6, 0.0, 1.0), 1.6)
	var ball := _span(side + "Foot", side + "ToeBase")
	var height: float = _rest["HeadTop_End"].origin.y
	var travel: float = g.speed * height * g.time * p
	var z: float = _rest["Hips"].origin.z + g.land * leg + ball.z - travel
	var ground := Vector3(x + ball.x, _rest[side + "ToeBase"].origin.y, z)
	# lift the heel further when the leg would not reach, instead of dragging the toes
	while pitch < 1.35 and (ground - Basis(Vector3.RIGHT, pitch) * ball).distance_to(hip) > leg * 0.985:
		pitch += 0.01
	return {"ankle": ground - Basis(Vector3.RIGHT, pitch) * ball, "pitch": pitch, "toe": minf(pitch, 0.0) + maxf(0.0, u - 0.8) * 1.25}

func _arm(side: String, p: float, g: Dictionary, chest: Basis, global: Dictionary) -> void:
	var out := 1.0 if side == "Left" else -1.0
	# each arm swings against the leg on its own side
	var swing := cos(TAU * (p - 0.02))
	var back: float = g.arm_back + g.arm * swing
	var upper := Basis(Vector3.RIGHT, back) * Vector3(out * 0.24, -1.0, 0.0).normalized()
	var flex: float = g.elbow - 0.3 * swing
	var fore := Basis(Vector3.RIGHT, back - flex) * Vector3(out * lerpf(-0.42, 0.02, swing * 0.5 + 0.5), -1.0, 0.0).normalized()
	var arm := side + "Arm"
	var r_upper := _aim(_span(arm, side + "ForeArm"), upper)
	var r_fore := _aim(r_upper * _span(side + "ForeArm", side + "Hand"), fore) * r_upper
	global[side + "Shoulder"] = chest * Basis(Vector3.UP, -out * 0.1 * swing) * _rest[side + "Shoulder"].basis
	global[arm] = chest * r_upper * _rest[arm].basis
	global[side + "ForeArm"] = chest * r_fore * _rest[side + "ForeArm"].basis
	global[side + "Hand"] = chest * r_fore * _rest[side + "Hand"].basis
