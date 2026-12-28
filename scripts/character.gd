extends Node3D
## Rigged, animated person. The models, their sources and licence are in assets/characters/README.md.

const M := preload("res://scripts/mesh_lib.gd")
const Gait := preload("res://scripts/gait.gd")
const Dance := preload("res://scripts/dance.gd")
const State := preload("res://scripts/state.gd")
const Headgear := preload("res://scripts/headgear.gd")
const DIR := "res://assets/characters/"
const CROWD := ["crowd_a", "crowd_b", "crowd_c", "crowd_d", "crowd_e", "crowd_f", "crowd_g", "crowd_h", "crowd_i", "crowd_j", "crowd_k", "crowd_l",
	"crowd_m", "crowd_n", "crowd_o", "crowd_p"]
## The city is built larger than life, so everyone is scaled to about this height in metres.
const HEIGHT := 2.95
## Ground speed, in body heights per second, at which each clip's feet do not slide.
const WALK_PACE := 0.82
const RUN_PACE := 1.97
## Where in the Walk clip the left foot lands.
const WALK_LAND := 0.5
## The player's own running clips, each used below the speed beside it (body heights per second).
const GAITS := [["Jog", Gait.JOG, 2.35], ["Stride", Gait.RUN, 3.7], ["Sprint", Gait.SPRINT, INF]]
## Garments that take the jacket colour. Their textures are white, so the colour shows as chosen.
const TINTED := {
	"crowd_a": ["Techwear jacket"], "crowd_b": ["Techwear jacket"],
	"crowd_c": ["Overcoat"], "crowd_d": ["Oversized tee"], "crowd_e": ["Uniform shirt"],
	"crowd_f": ["Open racing jacket"], "crowd_g": ["Basketball jersey"], "crowd_h": ["Open leather coat"], "crowd_i": ["Fatigue shirt"],
	"crowd_j": ["Suit jacket"], "crowd_k": SHIRT, "crowd_l": TEE,
	"crowd_m": ["Silk blouse"], "crowd_n": ["Open leather coat"], "crowd_o": ["Football shirt"], "crowd_p": UNIFORM,
	"top_techwear": ["Techwear jacket"], "top_street": TEE, "top_racer": ["Open racing jacket"], "top_suit": ["Suit jacket"], "top_coat": ["Overcoat"],
	"top_summer": SHIRT, "top_blouse": ["Silk blouse"], "top_work": UNIFORM, "top_club": ["Football shirt"], "top_shearling": ["Open leather coat"],
	"top_shoulder": ["Peplum top", "Lace sleeves"], "top_lace": ["Lace top"], "top_tank": ["Tank top"],
}
const UNIFORM := ["Fitted uniform shirt", "Fitted uniform loose short sleeves", "Fitted uniform open sleeve hems", "Fitted uniform collar",
	"Uniform chest pockets", "Uniform pocket flaps", "Epaulettes"]
## The parts of the player's trousers and skirts that take a colour.
const CLOTH := ["Techwear pants", "Baggy jeans", "Jeans legs", "Trousers", "Suit trousers", "Suit trousers creases", "Cargo pants", "Loose shorts fabric",
	"Loose shorts elastic waistband", "Pencil skirt", "Fitted mini skirt", "Fitted mini skirt waistband", "Fitted mini skirt hem", "Wrapper", "Outfit"]
## The parts of the player's head that take the colour of the hair.
const HAIR := ["Hair", "Scalp", "Buzz cut", "Hair spikes", "Braids"]
const TEE := ["Oversized tee", "Tee rib"]
const SHIRT := ["Resort shirt", "Short-sleeve resort shirt", "Resort shirt short loose sleeves", "Resort shirt open sleeve hems", "Resort shirt collar facing", "Resort shirt source collar"]
const NEAR := 45.0
const FAR := 90.0

## Clips for dealing with other people, shared by everyone. The two libraries differ in how the thumbs are built.
const MOVES := [preload("res://assets/characters/moves/moves_a.res"), preload("res://assets/characters/moves/moves_b.res")]
## The steps of the stage show, for the same two kinds of thumbs.
const SHOW := [preload("res://assets/characters/moves/show_a.res"), preload("res://assets/characters/moves/show_b.res")]
## Clips that play once and then give way to standing still. The rest repeat until told otherwise.
const ONCE := ["Bow", "Handshake", "Point", "Thumbs up", "Use _ press", "Pick up (ground)", "Put down _ drop (ground)", "Stand up (chair)"]
## Clips that play once and then hold their last pose.
const HELD := ["Sit down (chair)"]
## How far people can lean and turn their heads to look at someone, in radians.
const LOOK_YAW := 1.1
const LOOK_PITCH := 0.45

static var _materials := {}

var _anim: AnimationPlayer
var _height := HEIGHT
var _clip := ""
var _owed := 0.0
var _runner := false
var _phase := 0.0

## True after an animate() call in which a foot landed.
var stepped := false

var _skeleton: Skeleton3D
var _doing := ""
## While true this person stays on their seat: every clip plays with the legs of the sitting pose.
var seated := false:
	set(on):
		seated = on
		act("")
var _pace := 1.0
var _ease := 0.2
var _goal = null # Vector3 while walking somewhere for a scene
var _facing = null # Vector3 to turn to
var _eyes: Node3D # who to look at
var _gaze := Vector2.ZERO
var _arms := {"Right": _limp(), "Left": _limp()}
var _before := {} # bone poses to put back before the next frame of the clip
var _items := {}

var _body: Node3D

## Starts loading a model, so that a later setup() with it does not hold up the game.
static func fetch(model: String) -> void:
	for file in files(model):
		ResourceLoader.load_threaded_request(DIR + file + ".glb")

## The files that make up a model. The player's, such as "player/female|lace|mini|bob|1d5c70", is put together from three;
## the last two are the hairstyle and its colour, and without them it is the hair that body starts with.
static func files(model: String) -> Array:
	if not "|" in model:
		return [model]
	var part := model.split("|")
	return ["%s_low_%s" % [part[0], part[2]], "%s_top_%s" % [part[0], part[1]], "%s_head_%s" % [part[0], _hair(part)]]

static func _hair(part: Array) -> String:
	return part[3] if part.size() > 3 else State.OWN_HAIR[part[0].get_file()]

static func _dye(model: String) -> Color:
	var part := model.split("|")
	return Color(part[4] if part.size() > 4 else State.DYES.Teal)

static func _take(file: String) -> Node3D:
	var at := DIR + file + ".glb"
	var asked := ResourceLoader.load_threaded_get_status(at) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	return (ResourceLoader.load_threaded_get(at) if asked else load(at)).instantiate()

static func fetched(model: String) -> bool:
	return files(model).all(func(f): return ResourceLoader.load_threaded_get_status(DIR + f + ".glb") != ResourceLoader.THREAD_LOAD_IN_PROGRESS)

## Gives this person a body. Can be called again to change clothes on the spot.
func setup(model: String, jacket: Color, trim: Color, cloth := Color.WHITE) -> void:
	var parts := files(model)
	var body := _take(parts[0])
	if _body:
		remove_child(_body)
		_body.queue_free()
		_before.clear()
		_clip = ""
	_body = body
	_model = model
	_tucked.clear()
	_rig = null
	_left = 0.0
	_feet.clear()
	_eyeballs.clear()
	add_child(body)
	var skeleton: Skeleton3D = body.find_child("Skeleton3D", true, false)
	_skeleton = skeleton
	var native := skeleton.get_bone_global_rest(skeleton.find_bone("HeadTop_End")).origin.y
	# keep some of the difference between tall and short people
	_height = HEIGHT * clampf(native / 1.75, 0.94, 1.05)
	body.scale = Vector3.ONE * _height / native
	var dye := _dye(model)
	var gear := []
	var hair := []
	var tops := []
	for file in parts:
		var piece := body if file == parts[0] else _take(file)
		for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():
				var source: BaseMaterial3D = mesh.mesh.surface_get_material(i)
				var m := _material(source, file, i, jacket, trim, dye if source.resource_name in HAIR else cloth)
				if Headgear.is_gear(source.resource_name):
					gear.append([file, mesh, i, m])
				elif source.resource_name == "Hair" and "_head_" in file:
					hair = [mesh, i, m]
				match _tuck(source.resource_name, file, parts[0]):
					1: m = _drawn_in(m, 0.03)
					2: m = _nothing()
					3: m = _drawn_in(m, 0.012)
				mesh.set_surface_override_material(i, m)
				if source.resource_name == "Eyes":
					_eyeballs.append([mesh, i, m])
			if "_top_" in file:
				tops.append(mesh)
			if piece != body: # all parts of one body are made for the same skeleton
				mesh.owner = null
				mesh.get_parent().remove_child(mesh)
				skeleton.add_child(mesh)
				mesh.skeleton = NodePath("..")
		if piece != body:
			piece.free()
	if hair:
		Headgear.drape(hair, tops, skeleton, "%s %s" % [parts[1], parts[-1]])
	if gear:
		Headgear.fit(gear, skeleton, parts[-1])
	_anim = body.find_child("AnimationPlayer", true, false)
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in ["Idle", "Walk", "Run", "Talk with gestures"]:
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_runner = model.begins_with("player/")
	if _runner:
		# the library is shared by everyone with this model, so this happens once
		var library := _anim.get_animation_library("")
		for g in GAITS:
			if not library.has_animation(g[0]):
				library.add_animation(g[0], Gait.build(skeleton, _anim.get_animation("Run"), g[1]))
	if _doing and not _anim.has_animation(_doing):
		_learn(_doing)
	_play(_doing if _doing else "Idle", 1.0)
	# so that a crowd does not move in step
	if not _doing:
		_anim.advance(randf() * _anim.current_animation_length)

## Closes the eyes: the eyeballs take the colour of the skin around them.
func sleep(on: bool) -> void:
	if _shut: # caught in a blink
		_lid = 1.0
		_shut = false
		for e in _eyeballs:
			e[0].set_surface_override_material(e[1], e[2])
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			if mesh.mesh.surface_get_material(i).resource_name == "Eyes":
				if on and not _open.has(i):
					_open[i] = mesh.get_surface_override_material(i)
					mesh.set_surface_override_material(i, M.pbr(Color("9a6a52"), 0.7, 0.0))
				elif not on and _open.has(i):
					mesh.set_surface_override_material(i, _open[i])
	if not on:
		_open.clear()

var _open := {}

## Skirts that sit so high that a top is tucked into them at the waist.
const HIGH := ["pencil", "plaid", "wrap", "tiered"]

## Close-fitting tops of hers that go inside the waistband of trousers, shorts and the mini skirt.
const FITTED := ["tank", "blouse"]

## What becomes of the part of a top below the waist: 0 it shows, 1 it is drawn in, 2 it is hidden, 3 it is drawn in a little. The parts are, from the top, band, hem and tail.
static func _tuck(surface: String, top: String, low: String) -> int:
	var part := surface.get_slice(" ", surface.get_slice_count(" ") - 1)
	if not part in ["band", "hem", "tail"]:
		return 0
	if low.ends_with("low_ruffle"): # sits on the hips, and flares
		return 2 if part == "tail" else 0
	if top.ends_with("female_top_lace"): # its frill hangs over any waistband
		return 0
	if not HIGH.any(func(k): return low.ends_with("low_" + k)):
		if FITTED.any(func(k): return top.ends_with("female_top_" + k)):
			return 0 if low.ends_with("low_suit") else {"band": 0, "hem": 3, "tail": 2}[part] # the suit trousers sit too low at the back
		return 0
	if part != "band" or surface.contains("piping"):
		return 2
	if top.ends_with("top_street") or top.ends_with("top_shoulder"): # these hang over the waist
		return 0
	if low.ends_with("female_low_tiered") and FITTED.any(func(k): return top.ends_with("female_top_" + k)):
		return 0 # its waist is wide enough for a thin top as it is
	return 1

static func _drawn_in(m: BaseMaterial3D, by: float) -> BaseMaterial3D:
	var key := "in %d %.3f" % [m.get_instance_id(), by] # what is dyed stays in _materials, so the id keeps its meaning
	if not _materials.has(key):
		var tight: BaseMaterial3D = m.duplicate()
		tight.grow = true
		tight.grow_amount = -by
		_materials[key] = tight
	return _materials[key]

static func _nothing() -> BaseMaterial3D:
	if not _materials.has("nothing"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.albedo_color = Color.TRANSPARENT
		_materials["nothing"] = m
	return _materials["nothing"]

static func _material(source: BaseMaterial3D, model: String, surface: int, jacket: Color, trim: Color, cloth: Color) -> BaseMaterial3D:
	var part := source.resource_name.trim_suffix(" tail").trim_suffix(" band").trim_suffix(" hem")
	var own := model.get_file().trim_prefix("female_").trim_prefix("male_") # tops are dyed alike on both bodies
	var tint: bool = part in TINTED.get(own, [])
	if own.begins_with("low_"):
		tint = part in CLOTH
		jacket = cloth
	elif "_head_" in model and part in HAIR:
		tint = true
		jacket = cloth
	var glows := part.begins_with("Neon")
	var key := "%s|%d|%s|%s" % [model, surface, jacket if tint else null, trim if glows else null]
	if not _materials.has(key):
		var m: BaseMaterial3D = source.duplicate()
		if tint:
			m.albedo_color = Color(jacket, source.albedo_color.a) # lace stays sheer
		if own in ["top_lace", "top_blouse"]: # a slit at the edge shows the lining, not the street behind
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if own == "top_lace" and tint: # there is no body behind the holes in the lace
			m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		if glows:
			m.albedo_color = trim * 0.3
			m.emission_enabled = true
			m.emission = trim
			m.emission_energy_multiplier = 1.0
		else:
			# picks people out against dark streets
			m.rim_enabled = true
			m.rim = 0.35
		if model.begins_with("revue") and part.to_lower().contains("toigo"):
			# stage clothes catch the light
			m.metallic = 0.35
			m.roughness = 0.42
		_materials[key] = m
	return _materials[key]

## ease: seconds to blend over from the clip before.
func _play(clip: String, pace: float, ease := 0.2) -> void:
	if clip != _clip:
		var stride := _lands(_clip) >= 0.0 and _lands(clip) >= 0.0
		_clip = clip
		_anim.play(clip, ease)
		if stride:
			# carry on with the same foot, so the legs never cross-fade through each other
			_anim.seek(fposmod(_phase + _lands(clip), 1.0) * _anim.current_animation_length)
	_anim.speed_scale = pace

## Where in a clip the left foot lands, or -1 when it is not a walk or run.
func _lands(clip: String) -> float:
	if clip == "Walk":
		return WALK_LAND
	return 0.0 if clip in ["Jog", "Stride", "Sprint"] else -1.0

func _move(bodies: float, back := false) -> void:
	if bodies < 1.3:
		_play("Walk", clampf(bodies / WALK_PACE, 0.6, 1.6) * (-1.0 if back else 1.0))
	elif _runner:
		for g in GAITS:
			if bodies < g[2]:
				_play(g[0], clampf(bodies / g[1].speed, 0.7, 1.6))
				return
	else:
		_play("Run", clampf(bodies / RUN_PACE, 0.7, 2.6))

## speed is the ground speed in m/s; 0 means idle, below 0 is walking backwards.
func animate(dt: float, speed: float, talking := false) -> void:
	var back := speed < 0.0
	speed = absf(speed)
	stepped = false
	# distant people update less often, and people out of range not at all
	_owed += dt
	var cam := get_viewport().get_camera_3d()
	var away := cam.global_position.distance_to(global_position) if cam else 0.0
	if away > FAR or (away > NEAR and _owed < 0.1):
		_owed = minf(_owed, 0.2)
		return
	for i in _before:
		_skeleton.set_bone_pose_rotation(i, _before[i])
	_before.clear()
	if _rig:
		_rig.step(_owed)
		_settle(_owed)
		if away < CLOSE:
			_blink(_owed)
		_owed = 0.0
		return
	if speed >= 0.1:
		_move(speed / _height, back)
	elif _doing:
		_play(_doing, _pace, _ease)
		if doing() in ONCE and _anim.current_animation == "":
			_doing = SEAT if seated else ""
			_play(_doing if seated else "Idle", 1.0, 0.4)
	else:
		_play("Talk with gestures" if talking else "Idle", 1.0, 0.35)
	_anim.advance(_owed)
	_settle(_owed)
	var close := away < CLOSE
	_sway(_owed, speed if close else 0.0)
	if _leaning > 0.0:
		_bow_to(_lean_to, _leaning)
	_look(_owed)
	for side in _arms:
		_reach(side, _owed)
	_carry_load(_owed)
	_stand(_owed, speed, close)
	if close:
		_blink(_owed)
	if _lands(_clip) >= 0.0:
		var phase := fposmod(_anim.current_animation_position / _anim.current_animation_length - _lands(_clip), 1.0)
		stepped = int(phase * 2.0) != int(_phase * 2.0)
		_phase = phase
	_owed = 0.0

# ---------- moved by something else than clips ----------
var _rig: RefCounted # poses the skeleton instead of the clips while it is set
var _was := {} # the pose to come from, bone by bone
var _was_hips := Transform3D.IDENTITY
var _left := 0.0
var _whole := 1.0

## Hands the body to something with a step(dt), such as bedtime.gd, or back to the clips with null.
func give(rig: RefCounted, seconds := 0.35) -> void:
	melt(seconds)
	if _rig and rig == null: # start the next clip from its beginning
		_anim.stop(true)
		_clip = ""
	_rig = rig

## Flows from the pose of this moment into whatever comes next, also when the body is put somewhere else meanwhile.
func melt(seconds: float) -> void:
	_was.clear()
	for i in _skeleton.get_bone_count():
		_was[i] = _skeleton.get_bone_pose_rotation(i)
	var hips := _skeleton.find_bone("Hips")
	_was_hips = _skeleton.global_transform * _skeleton.get_bone_global_pose(hips)
	_left = seconds
	_whole = maxf(seconds, 0.001)

func _settle(dt: float) -> void:
	if _left <= 0.0:
		return
	_left -= dt
	var old := smoothstep(0.0, 1.0, clampf(_left / _whole, 0.0, 1.0))
	var hips := _skeleton.find_bone("Hips")
	for i in _was:
		if not _before.has(i):
			_before[i] = _skeleton.get_bone_pose_rotation(i)
		if i != hips:
			_skeleton.set_bone_pose_rotation(i, _skeleton.get_bone_pose_rotation(i).slerp(_was[i], old))
	var from := _skeleton.global_transform.affine_inverse() * _was_hips
	_skeleton.set_bone_pose_rotation(hips, _skeleton.get_bone_pose_rotation(hips).slerp(from.basis.get_rotation_quaternion(), old))
	_skeleton.set_bone_pose_position(hips, _skeleton.get_bone_pose_position(hips).lerp(from.origin, old))

## Gets ready to go to bed. edge and deep: from the middle of the sleeper to the edge, and down to the floor, in the world.
func bedtime(edge: float, deep: float) -> RefCounted:
	var k := _skeleton.global_basis.get_scale().x
	var rig := preload("res://scripts/bedtime.gd").new(_skeleton, _anim.get_animation("Idle"), edge / k, deep / k)
	rig.loft = 0.02 + loose() / k
	return rig

const WIDE := ["tiered", "wrap", "plaid", "ruffle"]
const SKIRTS := ["Outfit", "Wrapper"] # what these are called in the models
const BAGGY := ["street", "coat", "shearling", "techwear", "suit"]
var _model := ""
var _tucked := []

func wide_skirt() -> bool:
	return WIDE.any(func(k): return _model.ends_with("|" + k))

## How far the clothes stand off from the body, in the world, for whatever is laid over them.
func loose() -> float:
	return 0.08 if BAGGY.any(func(k): return "|" + k in _model) else 0.0

## Takes a wide skirt out of the way while it is under a quilt.
func tuck_skirt(on: bool) -> void:
	if on == not _tucked.is_empty() or (on and not wide_skirt()):
		return
	for t in _tucked:
		if is_instance_valid(t[0]):
			t[0].set_surface_override_material(t[1], t[2])
	_tucked.clear()
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false) if on else []:
		for i in mesh.mesh.get_surface_count():
			if mesh.mesh.surface_get_material(i).resource_name in SKIRTS:
				_tucked.append([mesh, i, mesh.get_surface_override_material(i)])
				mesh.set_surface_override_material(i, _nothing())

func scaled() -> float:
	return _skeleton.global_basis.get_scale().x

# ---------- acting ----------
## Plays one of the shared clips while standing. An empty name goes back to standing still.
func act(clip: String, pace := 1.0, ease := 0.3) -> void:
	var plain := clip
	if seated and clip == "":
		clip = SEAT
	elif seated and not clip in [SEAT, "Sit down (chair)", "Stand up (chair)"]:
		clip += ON_SEAT
	if clip and not _anim.has_animation(clip):
		if clip.ends_with(ON_SEAT):
			_learn_seated(plain)
		else:
			_learn(clip)
	if clip and clip == _clip and plain in ONCE:
		_anim.stop(true)
		_clip = ""
	if _doing != clip:
		for side in ["Left", "Right"]:
			if _items.get(side) and _items[side].name.begins_with("Phone"):
				hold(null, side).queue_free()
		if clip in ["Phone call", "Texting"]:
			var phone := M.add(self, M.rounded_box(0.11, 0.22, 0.025, 0.01), M.neon(Color("58c8ff"), 0.8))
			phone.name = "Phone"
			hold(phone, "Left" if clip == "Phone call" else "Right")
	_doing = clip
	_pace = pace
	_ease = ease

## Keeps a repeating clip in step with others: `at` is how many seconds into it everybody is.
func in_time(at: float) -> void:
	if _clip != _doing or _clip == "":
		return
	var long := _anim.current_animation_length
	if long > 0.0 and absf(wrapf(fposmod(at, long) - _anim.current_animation_position, -long * 0.5, long * 0.5)) > 0.06:
		_anim.seek(fposmod(at, long))

## Dances to the music, called for every frame: a new move from the list every 8 beats. Two dancers face to face go the same way
## when one of them is half a move ahead.
func dance(beat: float, moves: Array, ahead := 0.0) -> void:
	var move: String = moves[posmod(floori(beat / 8.0), moves.size())]
	if doing() != move:
		act(move, 1.0, 0.45)
	in_time((beat + ahead) / Dance.TEMPO)

## Ends a clip, unless something else has started since.
func stop(clip: String) -> void:
	if doing() == clip:
		act("")

func doing() -> String:
	return _doing.trim_suffix(ON_SEAT)

const SEAT := "Sit idle (chair)"
const ON_SEAT := " (seated)"
const LOWER := ["Hips", "Spine", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]

## The upper body of a clip on the legs of somebody sitting.
func _learn_seated(clip: String) -> void:
	for need in [clip, SEAT]:
		if not _anim.has_animation(need):
			_learn(need)
	var a: Animation = _anim.get_animation(clip).duplicate(true)
	for t in range(a.get_track_count() - 1, -1, -1):
		if String(a.track_get_path(t).get_concatenated_subnames()) in LOWER:
			a.remove_track(t)
	var sit := _anim.get_animation(SEAT)
	for t in sit.get_track_count():
		if String(sit.track_get_path(t).get_concatenated_subnames()) in LOWER:
			var n := a.add_track(sit.track_get_type(t))
			a.track_set_path(n, sit.track_get_path(t))
			a.track_insert_key(n, 0.0, sit.track_get_key_value(t, 0))
	_anim.get_animation_library("").add_animation(clip + ON_SEAT, a)

## How much lower and further back the head and shoulders are than when standing.
func drop() -> Vector3:
	return Vector3(0, -0.237, -0.305) * _height if seated else Vector3.ZERO

## Fits a shared clip to this body: the hips move in proportion, and bones the clip leaves out stand at rest,
## so that nothing is left over from the clip before.
func _learn(clip: String) -> void:
	if Dance.MOVES.has(clip):
		_anim.get_animation_library("").add_animation(clip, Dance.build(_skeleton, _anim.get_animation("Idle"), clip))
		return
	var thumb := _skeleton.get_bone_rest(_skeleton.find_bone("LeftHandThumb2")).basis.get_rotation_quaternion()
	var kind := 1 if thumb.y > 0.35 else 0
	var a: Animation = (MOVES if MOVES[0].has_animation(clip) else SHOW)[kind].get_animation(clip).duplicate(true)
	a.loop_mode = Animation.LOOP_NONE if clip in ONCE or clip in HELD else Animation.LOOP_LINEAR
	var path := String(_anim.get_animation("Idle").track_get_path(0)).get_slice(":", 0)
	var seen := {}
	var size := _skeleton.get_bone_global_rest(_skeleton.find_bone("Hips")).origin.y / 0.95
	for t in range(a.get_track_count() - 1, -1, -1):
		var bone := String(a.track_get_path(t).get_concatenated_subnames())
		if _skeleton.find_bone(bone) < 0:
			a.remove_track(t)
		elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			for k in a.track_get_key_count(t):
				a.track_set_key_value(t, k, a.track_get_key_value(t, k) * size)
		elif a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			seen[bone] = true
	for other in ["Idle", "Talk with gestures"]:
		var o := _anim.get_animation(other)
		for t in o.get_track_count():
			var bone := String(o.track_get_path(t).get_concatenated_subnames())
			if o.track_get_type(t) == Animation.TYPE_ROTATION_3D and not seen.has(bone):
				seen[bone] = true
				var n := a.add_track(Animation.TYPE_ROTATION_3D)
				a.track_set_path(n, "%s:%s" % [path, bone])
				a.rotation_track_insert_key(n, 0.0, o.rotation_track_interpolate(t, 0.0))
	_anim.get_animation_library("").add_animation(clip, a)

## Walks to a place in the world, and turns to face another. walk_on() does the moving.
func go(to: Vector3) -> void:
	_goal = to

func face(at) -> void:
	_facing = at

func arrived() -> bool:
	return _goal == null

## Is there already, for when a scene is skipped.
func hurry() -> void:
	if _goal != null:
		global_position = Vector3(_goal.x, global_position.y, _goal.z)
		_goal = null

## Moves one frame towards go() and face(). Returns the speed for animate().
func walk_on(dt: float, pace := 2.3) -> float:
	var speed := 0.0
	var turn = _facing
	if _goal != null:
		var way: Vector3 = _goal - global_position
		way.y = 0.0
		if way.length() <= pace * dt:
			global_position = Vector3(_goal.x, global_position.y, _goal.z)
			_goal = null
		else:
			global_position += way.normalized() * pace * dt
			speed = pace
			# short steps are taken facing the other person
			if way.length() > 1.2 or turn == null:
				turn = global_position + way
	if turn != null:
		var to: Vector3 = turn - global_position
		if Vector2(to.x, to.z).length() > 0.05:
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-dt * 9.0))
	return speed

## Turns the head towards someone, or back to straight ahead with null.
func watch(who: Node3D) -> void:
	_eyes = who

func eyes() -> Vector3:
	return to_global(Vector3(0, _height * 0.93, 0) + drop())

func height() -> float:
	return _height

## Moves a hand to a place in front of this person: x to their left, y up, z ahead, in metres. null lets go.
func reach(to, side := "Right") -> void:
	var arm: Dictionary = _arms[side]
	if to != null:
		arm.to = to
	arm.want = 1.0 if to != null else 0.0
	arm.sip = 0.0
	arm.tip = 0.0

## Brings what the hand holds to the lips, however the head moves. tip is how far it is tilted, in radians, to drink from it.
func sip(tip := 0.0, side := "Right") -> void:
	var arm: Dictionary = _arms[side]
	if arm.to == null:
		arm.to = mouth()
	arm.want = 1.0
	arm.sip = 1.0
	arm.tip = tip

## Bends the head: above 0 down to a bowl, below 0 back to finish a glass.
func nod(to: float) -> void:
	_nod_to = to

## Moves the jaw muscles along, or as much of that as can be seen.
func chew(on: bool) -> void:
	_chewing = on

static func _limp() -> Dictionary:
	return {"to": null, "want": 0.0, "w": 0.0, "at": null, "v": Vector3.ZERO, "sip": 0.0, "lips": 0.0, "tip": 0.0, "tilt": 0.0, "grip": 0.0}

## The mouth, for reach().
func mouth() -> Vector3:
	return Vector3(-0.05, _height * 0.885, 0.3) + drop()

## The lips, in the space of the skeleton.
func _lips() -> Vector3:
	var head := _skeleton.find_bone("Head")
	var rest_ := _skeleton.get_bone_global_rest(head)
	var top := _skeleton.get_bone_global_rest(_skeleton.find_bone("HeadTop_End")).origin.y
	return _skeleton.get_bone_global_pose(head) * (rest_.affine_inverse() * Vector3(0, top * 0.898, rest_.origin.z + 0.108))

func hand(side := "Right") -> Vector3:
	return _skeleton.global_transform * _palm(side)

## Where a joint is in the world.
func bone(which: String) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(which)).origin

func _palm(side: String) -> Vector3:
	return _skeleton.get_bone_global_pose(_skeleton.find_bone(side + "HandMiddle1")).origin

## Puts something in a hand, or takes it away again with null. Returns what was there.
func hold(item: Node3D, side := "Right") -> Node3D:
	var had: Node3D = _items.get(side)
	if had and had != item and is_instance_valid(had):
		had.get_parent().remove_child(had)
	_items[side] = item
	if item:
		if item.get_parent():
			item.get_parent().remove_child(item)
		add_child(item)
		_carry()
	return had

# ---------- things in both hands ----------
var _load: Node3D # a box, see gifts.gd
var _way := "" # how the hands go around it: under it like a tray, or at its sides
var _slip := Vector3.ZERO # what is left of the way from where the box was before
var _spin := 0.0
var _taken := false

## Holds a box in both hands with its middle at `at` (as for reach), or moves it there. From somebody else's hands it glides over.
func carry(item: Node3D, at: Vector3, way := "tray") -> void:
	if item != _load:
		let_go()
		var from: Transform3D = item.global_transform if item.is_inside_tree() else Transform3D()
		_taken = item.is_inside_tree()
		var giver := item.get_parent()
		if giver and giver.has_method("let_go") and giver._load == item:
			giver.let_go()
		elif giver:
			giver.remove_child(item)
		add_child(item)
		_load = item
		_spin = 0.0
		if _taken:
			item.global_transform = from
			# boxes look the same from the front and the back, so nobody has to turn one round
			_spin = wrapf(item.rotation.y, -PI * 0.5, PI * 0.5)
	_hands_at(item, at, way)

## Puts both hands to a box that somebody else holds out.
func reach_for(item: Node3D, way := "sides") -> void:
	_hands_at(item, to_local(item.global_position), way)

func _hands_at(item: Node3D, at: Vector3, way: String) -> void:
	_way = way
	for side in ["Left", "Right"]:
		reach(at + _spot(item, side), side)

## Where a hand goes on a box, from its middle.
func _spot(item: Node3D, side: String) -> Vector3:
	var half: Vector3 = item.get_meta("half")
	var out := 1.0 if side == "Left" else -1.0
	if _way == "tray":
		return Vector3(out * half.x * 0.5, -half.y - 0.05, -half.z * 0.45)
	return Vector3(out * (half.x + 0.05), -half.y * 0.3, -half.z * 0.3)

## Gives up the box and lowers the hands. Returns it, without a place in the world.
func let_go() -> Node3D:
	var had := _load
	_load = null
	if _way:
		_way = ""
		reach(null, "Left")
		reach(null)
	if had and is_instance_valid(had):
		remove_child(had)
		return had
	return null

func _carry_load(dt: float) -> void:
	if _load == null or not is_instance_valid(_load):
		return
	var middle := Vector3.ZERO
	for side in ["Left", "Right"]:
		middle += (to_local(hand(side)) - _spot(_load, side)) * 0.5
	if _taken:
		_slip = _load.position - middle
		_taken = false
	_slip *= exp(-dt * 9.0)
	_spin *= exp(-dt * 6.0)
	_load.position = middle + _slip
	_load.rotation = Vector3(0, _spin, 0)

## Things in the hand stay upright, so that nobody pours soup on the floor.
func _carry() -> void:
	for side in _items:
		if _items[side] and is_instance_valid(_items[side]):
			var item: Node3D = _items[side]
			var arm: Dictionary = _arms[side]
			var plain := to_local(hand(side)) + Vector3(0, 0.04, 0.05)
			item.position = plain
			item.basis = Basis.IDENTITY
			if item.has_meta("grip") and arm.grip > 0.0:
				var turn := Basis(Vector3.RIGHT, -arm.tilt)
				if item.has_meta("aim"): # long things point somewhere
					turn = Basis(Quaternion(Vector3.DOWN, _aim(item, arm)))
				item.position = plain.lerp(to_local(_skeleton.global_transform * _hold_at(side)), arm.grip)
				item.basis = turn

# ---------- hands ----------
## How a hand holds things: where the fingers and the palm of the right hand point, away from the mouth and at it (x is to the
## left, y up, z ahead), how far the fingers close and how far the thumb does, and how far the thing sits from the palm.
const GRIPS := {
	"cup": [Vector3(0.45, 0.0, 0.9), Vector3(0.9, 0.0, -0.45), Vector3(0.8, 0.05, 0.55), Vector3(0.55, 0.0, -0.8), [0.75, 0.75, 0.45], 0.35, 0.036],
	"bowl": [Vector3(0.75, 0.1, 0.65), Vector3(0.0, 1.0, -0.1), Vector3(0.8, 0.1, 0.5), Vector3(0.0, 1.0, -0.1), [0.35, 0.3, 0.2], 0.0, 0.028],
	"tray": [Vector3(0.3, 0.05, 0.95), Vector3(0.05, 1.0, -0.05), Vector3(0.3, 0.05, 0.95), Vector3(0.05, 1.0, -0.05), [0.12, 0.12, 0.08], 0.0, 0.0],
	"sides": [Vector3(0.1, -0.12, 1.0), Vector3(1.0, 0.12, -0.05), Vector3(0.1, -0.12, 1.0), Vector3(1.0, 0.12, -0.05), [0.2, 0.15, 0.1], 0.1, 0.0],
	"pinch": [Vector3(0.55, -0.15, 0.8), Vector3(0.6, -0.75, -0.3), Vector3(0.75, 0.3, -0.35), Vector3(0.1, -0.35, -0.9), [0.85, 0.7, 0.4], 0.45, 0.03],
}
static var _hands := {} # rest poses of hands, by skeleton and side

func _hand_rest(side: String) -> Dictionary:
	var key := "%s%s" % [_skeleton.get_bone_global_rest(_skeleton.find_bone(side + "HandIndex2")).origin, side]
	if _hands.has(key):
		return _hands[key]
	var at := func(b: String) -> Vector3: return _skeleton.get_bone_global_rest(_skeleton.find_bone(side + b)).origin
	var wrist := _skeleton.get_bone_global_rest(_skeleton.find_bone(side + "Hand"))
	var fingers: Vector3 = (at.call("HandMiddle1") - wrist.origin).normalized()
	var palm: Vector3 = fingers.cross(at.call("HandIndex1") - at.call("HandPinky1")).normalized()
	if palm.y > 0.0: # arms hang a little away from the body, so palms look down and in
		palm = -palm
	var out := {"frame": _frame(wrist.basis.orthonormalized().inverse() * fingers, wrist.basis.orthonormalized().inverse() * palm), "bones": [],
		"palm": wrist.affine_inverse() * at.call("HandMiddle1"), "normal": wrist.basis.orthonormalized().inverse() * palm}
	for finger in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
		for j in [1, 2, 3]:
			var bone := _skeleton.find_bone("%sHand%s%d" % [side, finger, j])
			var next := _skeleton.find_bone("%sHand%s%d" % [side, finger, j + 1])
			if bone < 0 or next < 0:
				continue
			var turn := _skeleton.get_bone_global_rest(bone).basis.orthonormalized()
			var along := (_skeleton.get_bone_global_rest(next).origin - _skeleton.get_bone_global_rest(bone).origin).normalized()
			# fingers close towards the palm, the thumb across it
			var to := palm if finger != "Thumb" else (palm + fingers * 0.3).normalized()
			out.bones.append([bone, _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion(), turn.inverse() * along.cross(to).normalized(), j - 1, finger == "Thumb"])
	_hands[key] = out
	return out

static func _frame(fingers: Vector3, palm: Vector3) -> Basis:
	var x := fingers.normalized()
	var y := (palm - x * palm.dot(x)).normalized()
	return Basis(x, y, x.cross(y))

static func _aim(item: Node3D, arm: Dictionary) -> Vector3:
	var a: Array = item.get_meta("aim")
	return a[0].normalized().slerp(a[1].normalized(), smoothstep(0.0, 1.0, arm.lips))

func _grip_of(side: String) -> Array:
	var item = _items.get(side)
	if item and is_instance_valid(item):
		return GRIPS[item.get_meta("grip")] if item.has_meta("grip") else []
	return GRIPS[_way] if _way else []

## The middle of a thing in the hand, in the space of the skeleton.
func _hold_at(side: String) -> Vector3:
	var wrist := _skeleton.get_bone_global_pose(_skeleton.find_bone(side + "Hand"))
	var hand_: Dictionary = _hand_rest(side)
	var item: Node3D = _items[side]
	var deep: float = _grip_of(side)[6] + item.get_meta("thick", 0.0)
	return wrist * (hand_.palm * 0.95) + wrist.basis.orthonormalized() * hand_.normal * deep

func _close_fingers(side: String, amount: float, grip: Array) -> void:
	for b in _hand_rest(side).bones:
		if not _before.has(b[0]):
			_before[b[0]] = _skeleton.get_bone_pose_rotation(b[0])
		var bend: float = grip[5] if b[4] else grip[4][b[3]]
		_skeleton.set_bone_pose_rotation(b[0], _skeleton.get_bone_pose_rotation(b[0]).slerp(b[1] * Quaternion(b[2], bend), amount))

func _set_global(bone: int, turn: Basis) -> void:
	if not _before.has(bone):
		_before[bone] = _skeleton.get_bone_pose_rotation(bone)
	var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.orthonormalized()
	_skeleton.set_bone_pose_rotation(bone, (above.inverse() * turn).get_rotation_quaternion())

func _look(dt: float) -> void:
	var want := Vector2.ZERO
	if _eyes and is_instance_valid(_eyes):
		var to := to_local(_eyes.eyes() if _eyes.has_method("eyes") else _eyes.global_position) - Vector3(0, _height * 0.93, 0) - drop()
		want = Vector2(atan2(to.x, to.z), atan2(-to.y, Vector2(to.x, to.z).length()))
		if absf(want.x) > 2.0: # behind
			want = Vector2.ZERO
	var far := 0.45 if seated else LOOK_YAW
	want = want.clamp(Vector2(-far, -LOOK_PITCH), Vector2(far, LOOK_PITCH))
	_nod = lerpf(_nod, _nod_to, 1.0 - exp(-dt * 7.0))
	want = want.lerp(Vector2(want.x * 0.4, _nod_to), minf(1.0, absf(_nod) * 6.0))
	_munch += dt
	if _chewing:
		want.y += 0.035 * sin(_munch * 13.0)
	_gaze = _gaze.lerp(want, 1.0 - exp(-dt * (6.0 if not _chewing else 14.0)))
	if _gaze.length() < 0.01:
		return
	for part in [["Spine2", 0.12], ["Neck", 0.34], ["Head", 0.54]]:
		var i := _skeleton.find_bone(part[0])
		var now := _skeleton.get_bone_global_pose(i).basis.orthonormalized()
		_set_global(i, Basis(Vector3.UP, _gaze.x * part[1]) * Basis(Vector3.RIGHT, _gaze.y * part[1]) * now)

var _nod := 0.0
var _nod_to := 0.0
var _chewing := false
var _munch := 0.0

func _reach(side: String, dt: float) -> void:
	var arm: Dictionary = _arms[side]
	arm.w = move_toward(arm.w, arm.want, dt * 2.8)
	arm.lips = move_toward(arm.lips, arm.sip, dt * 3.4)
	arm.tilt = lerpf(arm.tilt, arm.tip, 1.0 - exp(-dt * 6.0))
	var grip := _grip_of(side)
	arm.grip = move_toward(arm.grip, 1.0 if grip and arm.want > 0.0 else 0.0, dt * 4.0)
	if arm.w <= 0.0:
		arm.at = null
		arm.v = Vector3.ZERO
	elif arm.at == null:
		arm.at = arm.to
	else: # hands speed up and slow down, and go through places instead of stopping at each
		var left := dt
		while left > 0.0:
			var h := minf(left, 0.02)
			arm.v += ((arm.to - arm.at) * 210.0 - arm.v * 27.0) * h
			arm.at += arm.v * h
			left -= h
	if arm.w > 0.0 and arm.to != null:
		var up := _skeleton.find_bone(side + "Arm")
		var fore := _skeleton.find_bone(side + "ForeArm")
		var wrist := _skeleton.find_bone(side + "Hand")
		var a := _skeleton.get_bone_global_pose(up).origin
		var b := _skeleton.get_bone_global_pose(fore).origin
		var c := _skeleton.get_bone_global_pose(wrist).origin
		var hand_turn := _skeleton.get_bone_global_pose(wrist).basis.orthonormalized()
		var raised := smoothstep(0.0, 1.0, arm.lips)
		if arm.grip > 0.0 and grip:
			var flip := Vector3(1.0 if side == "Right" else -1.0, 1, 1)
			var turn: Basis = _frame(grip[0].lerp(grip[2], raised) * flip, grip[1].lerp(grip[3], raised) * flip) * _hand_rest(side).frame.inverse()
			turn = Basis(Vector3.RIGHT, -arm.tilt) * turn
			hand_turn = hand_turn.slerp(turn.orthonormalized(), smoothstep(0.0, 1.0, minf(arm.grip, arm.w)))
		var l1 := (b - a).length()
		var l2 := (c - b).length()
		# aim the palm, not the wrist
		var palm_at: Vector3 = hand_turn * (_skeleton.get_bone_global_pose(wrist).affine_inverse() * _palm(side))
		var goal: Vector3 = _skeleton.global_transform.affine_inverse() * to_global(arm.at) - palm_at
		if raised > 0.0 and _items.get(side) and is_instance_valid(_items[side]) and grip:
			var item: Node3D = _items[side]
			var scale_ := _skeleton.global_basis.get_scale().x
			var held_by := Basis(Quaternion(Vector3.DOWN, _aim(item, arm))) if item.has_meta("aim") else Basis(Vector3.RIGHT, -arm.tilt)
			var edge: Vector3 = held_by * item.get_meta("edge", Vector3.ZERO) / scale_
			var held: Vector3 = hand_turn * (_hand_rest(side).palm * 0.95 + _hand_rest(side).normal * (grip[6] + item.get_meta("thick", 0.0)))
			goal = goal.lerp(_lips() - edge - held, raised)
		goal = c.lerp(goal, smoothstep(0.0, 1.0, arm.w))
		var d := clampf((goal - a).length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.995)
		var dir := (goal - a).normalized()
		# elbows hang down and a little out
		var pole := Vector3(0.45 if side == "Left" else -0.45, -1.0, -0.25)
		pole = (pole - dir * pole.dot(dir)).normalized()
		var bend := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
		var natural := (b - a) - dir * (b - a).dot(dir)
		if natural.length() > 0.01:
			pole = natural.normalized().lerp(pole, arm.w).normalized()
		var elbow := a + (dir * cos(bend) + pole * sin(bend)) * l1
		var tip := a + dir * d
		_set_global(up, Basis(Quaternion((b - a).normalized(), (elbow - a).normalized())) * _skeleton.get_bone_global_pose(up).basis.orthonormalized())
		var now := _skeleton.get_bone_global_pose(wrist).origin - _skeleton.get_bone_global_pose(fore).origin
		_set_global(fore, Basis(Quaternion(now.normalized(), (tip - elbow).normalized())) * _skeleton.get_bone_global_pose(fore).basis.orthonormalized())
		_set_global(wrist, hand_turn)
		if grip and arm.grip > 0.0:
			_close_fingers(side, minf(arm.grip, arm.w), grip)
	_carry()

# ---------- standing ----------
const CLOSE := 22.0
## Clips that are done standing on one spot.
const PLANTED := ["Idle", "Talk with gestures", "Talk", "Wave", "Point", "Thumbs up", "Laugh", "Texting", "Phone call", "Look around", "Use _ press", "Clap", "Bow", "Handshake", "Carry idle"]
const STEP := 0.3 # seconds
var _feet := {}
var _stepping := ""
var _pivot := 0.0 # how fast they turn, in radians a second
var _stood := 0.0

## Feet stay where they are while somebody turns, shifts or comes to a stop, and follow in steps instead of sliding.
func _stand(dt: float, speed: float, close: bool) -> void:
	var on: bool = close and speed < 0.1 and not seated and _clip in PLANTED and is_inside_tree()
	if not close:
		_feet.clear()
		return
	var scale_ := _skeleton.global_basis.get_scale().x
	# somebody who keeps turning steps quicker, and puts the foot where they will face
	if dt > 0.0:
		_pivot = lerpf(_pivot, clampf(angle_difference(_stood, global_rotation.y) / dt, -4.0, 4.0), 1.0 - exp(-dt * 14.0))
	_stood = global_rotation.y
	var ahead := _pivot * 0.13 if speed < 0.1 else 0.0
	var pace := lerpf(STEP, 0.19, minf(1.0, absf(ahead) / 0.35))
	var worst := ""
	var most := 0.17
	for side in ["Left", "Right"]:
		var clip: Vector3 = _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(side + "Foot")).origin
		var yaw := global_rotation.y + ahead
		clip = global_position + (clip - global_position).rotated(Vector3.UP, ahead)
		if not _feet.has(side):
			_feet[side] = {"at": clip, "yaw": yaw, "t": 1.0, "from": clip, "turn": yaw, "w": 0.0}
		var f: Dictionary = _feet[side]
		if Vector2(clip.x - f.at.x, clip.z - f.at.z).length() > 1.6 or absf(clip.y - f.at.y) > 1.0:
			f.at = clip
			f.yaw = yaw
			f.t = 1.0
		if not on:
			f.w = move_toward(f.w, 0.0, dt * 7.0)
			if f.w <= 0.0:
				f.at = clip
				f.yaw = yaw
			f.t = 1.0
			continue
		f.w = 1.0
		if f.t < 1.0:
			f.t = minf(1.0, f.t + dt / pace)
			var k := smoothstep(0.0, 1.0, f.t)
			f.at = f.from.lerp(clip, k)
			f.yaw = lerp_angle(f.turn, yaw, k)
			if f.t >= 1.0:
				_stepping = ""
				stepped = true
		else:
			var off: float = Vector2(clip.x - f.at.x, clip.z - f.at.z).length() + absf(angle_difference(f.yaw, yaw)) * 0.4
			if off > most:
				most = off
				worst = side
	if on and worst and (_stepping == "" or _feet[_stepping].t >= 1.0):
		_stepping = worst
		_feet[worst].t = 0.0
		_feet[worst].from = _feet[worst].at
		_feet[worst].turn = _feet[worst].yaw
	for side in ["Left", "Right"]:
		if _feet[side].w > 0.0:
			_place_foot(side, _feet[side], scale_)

func _place_foot(side: String, f: Dictionary, scale_: float) -> void:
	var hip := _skeleton.find_bone(side + "UpLeg")
	var knee := _skeleton.find_bone(side + "Leg")
	var ankle := _skeleton.find_bone(side + "Foot")
	var a := _skeleton.get_bone_global_pose(hip).origin
	var b := _skeleton.get_bone_global_pose(knee).origin
	var c := _skeleton.get_bone_global_pose(ankle).origin
	var foot := _skeleton.get_bone_global_pose(ankle).basis.orthonormalized()
	var want: Vector3 = _skeleton.global_transform.affine_inverse() * f.at
	var lift: float = 0.13 / scale_ * sin(PI * f.t) if f.t < 1.0 else 0.0
	var goal: Vector3 = c + Vector3(want.x - c.x, 0, want.z - c.z) * f.w + Vector3(0, lift, 0)
	var twist: float = angle_difference(global_rotation.y, f.yaw) * f.w
	if goal.distance_to(c) < 0.004 and absf(twist) < 0.01:
		return
	var l1 := (b - a).length()
	var l2 := (c - b).length()
	var d: float = clampf((goal - a).length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.998)
	var dir: Vector3 = (goal - a).normalized()
	var pole: Vector3 = (b - a) - dir * (b - a).dot(dir)
	pole = (pole + Vector3(0, 0, 0.03)).rotated(Vector3.UP, twist * 0.5)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var bend: float = acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var mid: Vector3 = a + (dir * cos(bend) + pole * sin(bend)) * l1
	var tip: Vector3 = a + dir * d
	_set_global(hip, Basis(Quaternion((b - a).normalized(), (mid - a).normalized())) * _skeleton.get_bone_global_pose(hip).basis.orthonormalized())
	var now := _skeleton.get_bone_global_pose(ankle).origin - _skeleton.get_bone_global_pose(knee).origin
	_set_global(knee, Basis(Quaternion(now.normalized(), (tip - mid).normalized())) * _skeleton.get_bone_global_pose(knee).basis.orthonormalized())
	_set_global(ankle, Basis(Vector3.UP, twist) * foot)

var _heading := 0.0
var _went := 0.0
var _bank := Vector2.ZERO

## Leans into turns, and a little forwards or back when speeding up or slowing down.
func _sway(dt: float, speed: float) -> void:
	if dt <= 0.0:
		return
	var turn := angle_difference(_heading, rotation.y) / dt
	var push := (speed - _went) / dt
	_heading = rotation.y
	_went = speed
	var want := Vector2(clampf(push * 0.003, -0.07, 0.1), clampf(-turn * speed * 0.0035, -0.14, 0.14))
	_bank = _bank.lerp(want if speed > 0.1 or absf(push) > 1.0 else Vector2.ZERO, 1.0 - exp(-dt * 7.0))
	_body.rotation = Vector3(_bank.x, 0, _bank.y)

var _eyeballs := []
var _lid := 2.0

func _blink(dt: float) -> void:
	_lid -= dt
	if not _open.is_empty() or _eyeballs.is_empty():
		return
	var shut := _lid < 0.0
	if _lid < -0.11:
		_lid = randf_range(2.0, 5.5)
		shut = false
	if shut != _shut:
		_shut = shut
		for e in _eyeballs:
			if is_instance_valid(e[0]):
				e[0].set_surface_override_material(e[1], M.pbr(Color("9a6a52"), 0.7, 0.0) if shut else e[2])

var _shut := false

## Leans the head and back towards a point in the world, for a kiss. 0 is upright.
func lean(to: Vector3, amount: float) -> void:
	_leaning = amount
	_lean_to = to

var _leaning := 0.0
var _lean_to := Vector3.ZERO

func _bow_to(want: Vector3, amount: float) -> void:
	# the face, not the middle of the head, is what should arrive
	var goal := _skeleton.global_transform.affine_inverse() * want
	var hip := _skeleton.find_bone("Spine")
	var head := _skeleton.find_bone("Head")
	var pivot := _skeleton.get_bone_global_pose(hip).origin
	var lips := _skeleton.get_bone_global_pose(head).origin
	var ahead := Vector3(goal.x - lips.x, 0, goal.z - lips.z).normalized()
	lips += ahead * 0.07 + Vector3(0, 0.03, 0)
	var by := Quaternion((lips - pivot).normalized(), (goal - pivot).normalized())
	_set_global(hip, Basis(Quaternion.IDENTITY.slerp(by, amount)) * _skeleton.get_bone_global_pose(hip).basis.orthonormalized())
	# heads tilt to pass each other's nose
	_set_global(head, Basis(ahead, 0.28 * amount) * _skeleton.get_bone_global_pose(head).basis.orthonormalized())

## Lets go of everything a scene set up.
func rest() -> void:
	if _rig:
		give(null, 0.0)
	_leaning = 0.0
	nod(0.0)
	chew(false)
	act("")
	_goal = null
	_facing = null
	watch(null)
	var box := let_go()
	if box:
		box.queue_free()
	_slip = Vector3.ZERO
	for side in ["Left", "Right"]:
		reach(null, side)
		var item := hold(null, side)
		if item and is_instance_valid(item):
			item.queue_free()
