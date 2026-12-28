extends RefCounted
## What the player does in their own loft, alone or with somebody they asked over. Works like the scenes in scenes.gd, which
## calls these by name. Where things stand comes from `places` in interior.gd.
const M := preload("res://scripts/mesh_lib.gd")
const Person := preload("res://scripts/character.gd")
const Pool := preload("res://scripts/pool.gd")
const Skyline := preload("res://scripts/skyline.gd")

var s # scenes.gd
var main

func _init(scenes) -> void:
	s = scenes
	main = scenes.main

func _there(what: String):
	return main.room.places[what]

## Puts somebody somewhere at once, on a seat or on their feet.
func _put(p: Node3D, at: Transform3D, seated := false) -> void:
	p.seated = seated
	p.face(null)
	p.global_transform = at
	p.go(at.origin)
	p.hurry()

static func _stand(at: Vector3, towards: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(towards.x - at.x, towards.z - at.z)), at)

func _film(from: Vector3, at: Vector3) -> void:
	s._shot = [from, at]
	s._cut = true
	s._mix = 1.0

## The guest, or null when the player is alone.
func _guest() -> Node3D:
	return s.other if is_instance_valid(s.other) else null

## In the dark both get up from the sofa and stand somewhere else in the loft. False when somebody left meanwhile.
func _go_over(mine: Transform3D, theirs: Transform3D, from: Vector3, at: Vector3) -> bool:
	await s._fade(1.0)
	if s.leaving or main.room == null:
		return false
	_put(main.player, mine)
	if _guest():
		_put(_guest(), theirs)
	_film(from, at)
	await s._for(0.3)
	await s._fade(0.0)
	return true

## Back to the sofa, or to where the player stood.
func _back(from: Transform3D) -> void:
	await s._fade(1.0)
	if main.room == null:
		return
	for p in [main.player, _guest()]:
		if p:
			p.lean(Vector3.ZERO, 0.0)
			p.nod(0.0)
			p.act("")
			for side in ["Left", "Right"]:
				p.reach(null, side)
				_drop(p, side)
	if s.stage.get("kind", "") == "booth":
		s._sit_down()
		s._shot = s.stage.cam
	else:
		_put(main.player, from)
		s._shot = []
		s._mix = 0.0
		s._last = []
	s._cut = true
	await s._for(0.2)
	await s._fade(0.0)

func _drop(p: Node3D, side: String) -> void:
	var item: Node3D = p.hold(null, side)
	if item and is_instance_valid(item):
		item.queue_free()

# ---------- pool ----------
## A break and two more shots. Two people take turns.
func _pool(_thing: String, _line: String) -> void:
	var me: Node3D = main.player
	var from := me.global_transform
	var table: Pool = _there("pool")
	var middle: Vector3 = table.global_position
	table.rack()
	var floor_ := Vector3(middle.x, 0, middle.z)
	var waits := [floor_ + Vector3(-0.3, 0, 2.7), floor_ + Vector3(2.4, 0, 2.7)]
	var first := true
	for turn in 3:
		var them := _guest()
		var up: Node3D = them if them and turn % 2 else me
		var idle: Node3D = (me if up == them else them) if them else null
		var shot := table.aim()
		if first:
			shot = {"way": Vector2(1.0, 0.012).normalized(), "speed": 7.5, "opening": true}
		var way := Vector3(shot.way.x, 0, shot.way.y)
		var white := middle + Vector3(table.balls[0].at.x, 0, table.balls[0].at.y)
		var stand := white - way * table.back_off(shot.way)
		stand.y = 0.0
		var side := Vector3.UP.cross(way)
		stand -= side * -0.3 # the cue runs past the right hip
		var rest_at: Vector3 = waits[0] if stand.distance_to(waits[0]) > stand.distance_to(waits[1]) else waits[1]
		if stand.distance_to(rest_at) < 1.8:
			rest_at = floor_ + Vector3(0, 0, -3.0)
		var eye := middle + way * 2.9 + side * (1.7 if side.z < 0.0 else -1.7) + Vector3(0, 1.75, 0)
		var look := middle - way * 0.9 + Vector3(0, 0.45, 0)
		eye = look + (eye - look).normalized() * main.clear_view(look, (eye - look).normalized(), (eye - look).length())
		if first or s._skip:
			if not await _go_over(_stand(stand, stand + way) if up == me else _stand(rest_at, middle), _stand(rest_at, middle) if up == me else _stand(stand, stand + way), eye, look):
				break
			first = false
		else:
			_put(up, _stand(stand, stand + way))
			if idle:
				_put(idle, _stand(rest_at, middle))
			_film(eye, look)
		if s._skip or not is_instance_valid(up):
			break
		await _strike(table, up, idle, shot)
		if s._skip or not is_instance_valid(up):
			break
	if is_instance_valid(table):
		table.put_cue_away()
		var won := 9 - 1 - table.left()
		if not s._skip:
			s._say("", "%s down. %s" % [["None", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "All"][won], "The table is lying." if won == 0 else "Rack them again some time."])
			me.act("Cheer" if won > 1 else "Laugh")
			if _guest():
				_guest().act("Laugh")
			await s._for(1.6)
			s._say("", "")
	await _back(from)

func _strike(table: Pool, up: Node3D, idle: Node3D, shot: Dictionary) -> void:
	var way := Vector3(shot.way.x, 0, shot.way.y)
	var white: Vector3 = table.to_global(table.balls[0].node.position)
	var bridge_far := minf(1.08, white.distance_to(Vector3(up.global_position.x, white.y, up.global_position.z)) - 0.3)
	if idle:
		idle.watch(up)
	up.watch(null)
	var t := 0.0
	var hit := false
	while t < 1.75 and not s._skip and is_instance_valid(up):
		# two practice strokes, then the real one
		var pull := 0.12 + 0.1 * sin(t * 6.5) if t < 1.35 else (0.3 - 2.4 * (t - 1.35) if t < 1.48 else -0.1)
		pull = lerpf(0.12, pull, smoothstep(0.0, 0.4, t))
		var tip := white - way * (Pool.R + pull)
		var down := smoothstep(0.0, 0.55, t)
		up.lean(white + Vector3(0, 0.75, 0) - way * 0.35, 0.72 * down)
		up.nod(-0.12 * down)
		table.cue.global_transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)) * Basis(Vector3.RIGHT, -0.09), tip + Vector3(0, 0.005, 0))
		var butt: Vector3 = table.cue.to_global(Vector3(0, 0, white.distance_to(Vector3(up.global_position.x, white.y, up.global_position.z)) - 0.05))
		var bridge: Vector3 = up.global_position + way * bridge_far
		bridge = table.cue.to_global(Vector3(0, 0, table.cue.to_local(Vector3(bridge.x, tip.y, bridge.z)).z)) - Vector3(0, 0.03, 0)
		up.reach(up.to_local(bridge), "Left")
		up.reach(up.to_local(butt), "Right")
		if t >= 1.44 and not hit:
			hit = true
			table.strike(shot.way, shot.speed, shot.has("opening"))
			main.audio.beep(900, 0.03)
		if hit:
			_roll(table, 0.05 if t < 0.0 else s._step)
		t += await s._tick
	if not is_instance_valid(up) or not is_instance_valid(table):
		return
	up.lean(white + Vector3(0, 0.75, 0), 0.0)
	up.nod(0.0)
	up.reach(null, "Left")
	up.reach(null, "Right")
	table.put_cue_away()
	t = 0.0
	while t < 2.3 and table.rolling() and not s._skip and is_instance_valid(table):
		var dt: float = await s._tick
		t += dt
		if is_instance_valid(table):
			_roll(table, dt)
	while is_instance_valid(table) and table.rolling(): # whatever still creeps comes to rest
		table.step(0.05)
	await s._for(0.35)

func _roll(table: Pool, dt: float) -> void:
	match table.step(dt):
		"hit": main.audio.beep(1500, 0.02)
		"drop": main.audio.beep(180, 0.09)

# ---------- the kitchen ----------
## Something from the pan, eaten on the spot. A guest does the chopping.
func _cook(_thing: String, _line: String) -> void:
	var me: Node3D = main.player
	var from := me.global_transform
	var hob: Vector3 = _there("hob")
	var mine := _stand(Vector3(hob.x - 1.32, 0, hob.z), hob)
	var theirs := _stand(mine.origin + Vector3(0, 0, 1.5), hob + Vector3(0, 0, 1.5))
	var eye := mine.origin + (Vector3(-1.1, 2.7, -3.5) if _guest() == null else Vector3(-3.6, 3.2, -1.6))
	var look := mine.origin + Vector3(0.45, 1.65, 0.0 if _guest() == null else 0.5)
	eye = look + (eye - look).normalized() * main.clear_view(look, (eye - look).normalized(), (eye - look).length())
	if await _go_over(mine, theirs, eye, look):
		var steam := _steam(hob + Vector3(0, 0.1, 0), 1.3)
		var spoon := _tool("spoon")
		me.hold(spoon)
		var them := _guest()
		if them:
			them.watch(null)
			them.hold(_tool("knife"))
		me.watch(null)
		var t := 0.0
		while t < 4.6 and not s._skip:
			var toss := maxf(0.0, sin((t - 3.0) * PI / 0.7)) if t > 3.0 and t < 3.7 else 0.0
			me.nod(0.2 - 0.1 * toss)
			me.reach(me.to_local(hob + Vector3(-0.16 + 0.1 * cos(t * 5.0), 0.42 + 0.2 * toss, 0.1 * sin(t * 5.0))))
			me.reach(me.to_local(hob + Vector3(-0.52, 0.14 + 0.16 * toss, -0.3)), "Left")
			if is_instance_valid(them):
				var chop := absf(sin(t * 8.0))
				them.nod(0.2)
				them.reach(them.to_local(hob + Vector3(-0.3, 0.2 + 0.16 * chop, 1.4 - 0.05 * fmod(t, 2.0))))
				them.reach(them.to_local(hob + Vector3(-0.3, 0.14, 1.66)), "Left")
			t += await s._tick
		if is_instance_valid(steam):
			steam.queue_free()
		me.nod(0.0)
		me.reach(null, "Left")
		_drop(me, "Right")
		me.reach(null)
		if is_instance_valid(them):
			them.nod(0.0)
			them.reach(null, "Left")
			them.reach(null)
			_drop(them, "Right")
			s._begin_watching()
		if not s._skip:
			var bowl: Node3D = s._thing("bowl")
			if is_instance_valid(them):
				var other_bowl: Node3D = s._thing("bowl")
				s._slurp(them, other_bowl, 2)
			await s._slurp(me, bowl, 2)
			s._put_away(me, "Left")
			s._put_away(me, "Right")
			if is_instance_valid(them):
				s._put_away(them, "Left")
				s._put_away(them, "Right")
			me.act("Thumbs up")
			await s._for(1.0)
	await _back(from)

func _tool(kind: String) -> Node3D:
	var n := Node3D.new()
	if kind == "spoon":
		M.add(n, M.cylinder(0.014, 0.014, 0.62, 8), M.pbr(Color("a8743c"), 0.6, 0.0), Vector3(0, -0.1, 0))
		M.add(n, M.sphere(0.055), M.pbr(Color("a8743c"), 0.6, 0.0), Vector3(0, -0.42, 0)).scale = Vector3(1.0, 1.3, 0.4)
	else:
		M.add(n, M.rounded_box(0.035, 0.2, 0.05, 0.01), M.pbr(Color("201c1a"), 0.5, 0.0), Vector3(0, -0.02, 0))
		M.add(n, M.rounded_box(0.012, 0.1, 0.36, 0.004), M.pbr(Color("d0d6da"), 0.15, 0.95), Vector3(0, -0.1, 0.22))
	n.set_meta("grip", "pinch")
	n.set_meta("thick", 0.0)
	n.set_meta("edge", Vector3.ZERO)
	return n

func _steam(at: Vector3, size: float, much := 0.3) -> Node3D:
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	card.center_offset = Vector3(0, 0.5, 0)
	var mist := ShaderMaterial.new()
	mist.shader = preload("res://shaders/steam.gdshader")
	mist.set_shader_parameter("noise", main.room.kit.noise)
	mist.set_shader_parameter("color", Color(0.9, 0.94, 0.96, much))
	var cloud := M.add(main.room, card, mist, Vector3.ZERO, false)
	cloud.global_position = at
	cloud.scale = Vector3.ONE * size
	cloud.extra_cull_margin = 2.0
	return cloud

func _brew(_thing: String, _line: String) -> void:
	var me: Node3D = main.player
	s._face_stage()
	s._film_me(0.8, 3.2)
	await s._for(0.3)
	me.act("Use _ press", 1.2)
	main.audio.beep(420, 0.5)
	await s._for(1.3)
	me.act("")
	me.hold(s._thing("cup"))
	s._zoom = 0.8
	await s._sip(me, 2)
	s._put_away(me, "Right")
	me.act("Thumbs up")
	await s._for(0.9)
	s._shot = []

# ---------- sitting about ----------
func _sit(what: String) -> Transform3D:
	await s._fade(1.0)
	var from: Transform3D = main.player.global_transform
	if s.leaving or main.room == null:
		return from
	var seat: Dictionary = _there(what)
	_put(main.player, seat.at, true)
	_film(seat.cam[0], seat.cam[1])
	await s._for(0.3)
	await s._fade(0.0)
	return from

func _rise(from: Transform3D) -> void:
	await s._fade(1.0)
	var me: Node3D = main.player
	for side in ["Left", "Right"]:
		me.reach(null, side)
		_drop(me, side)
	me.nod(0.0)
	_put(me, from)
	s._shot = []
	s._mix = 0.0
	s._last = []
	await s._fade(0.0)

func _lounge(_thing: String, _line: String) -> void:
	var me: Node3D = main.player
	var from := await _sit("sofa")
	if not s._skip:
		me.hold(s._thing("cup"))
		await s._sip(me, 1)
		await s._for(0.8)
		me.nod(-0.14)
		await s._for(1.6)
		me.nod(0.05)
		await s._sip(me, 1)
		await s._for(0.6)
	await _rise(from)

func _read(_thing: String, _line: String) -> void:
	var me: Node3D = main.player
	var from := await _sit("nook")
	if not s._skip:
		var book := Node3D.new()
		for k in 2:
			var half := M.add(book, M.rounded_box(0.24, 0.03, 0.34, 0.01), M.pbr(Color("8a2a3a"), 0.7, 0.0), Vector3(0.115 * (1 - k * 2), 0, 0))
			half.rotation.z = 0.22 * (1 - k * 2)
			var page := M.add(book, M.rounded_box(0.22, 0.02, 0.31, 0.01), M.pbr(Color("efe6d2"), 0.9, 0.0), Vector3(0.112 * (1 - k * 2), 0.022, 0))
			page.rotation.z = 0.22 * (1 - k * 2)
		book.set_meta("half", Vector3(0.23, 0.04, 0.17))
		var leaf := M.add(book, M.rounded_box(0.21, 0.004, 0.3, 0.001), M.pbr(Color("f6eedc"), 0.9, 0.0), Vector3(0, 0.05, 0))
		leaf.visible = false
		me.carry(book, Vector3(0, me.height() * 0.6, 0.62) + me.drop())
		me.nod(0.24)
		var t := 0.0
		while t < 6.0 and not s._skip:
			var u := fmod(t, 3.0) - 2.2
			leaf.visible = u > 0.0
			if u > 0.0: # a page goes over
				var a := lerpf(0.25, PI - 0.25, smoothstep(0.0, 0.8, u))
				leaf.position = Vector3(-cos(a) * 0.105, 0.04 + sin(a) * 0.1, 0)
				leaf.rotation.z = -a
			t += await s._tick
		var had: Node3D = me.let_go()
		if had:
			had.queue_free()
	await _rise(from)

# ---------- the bath ----------
## Like the shower: a solid square over the body, swimwear under it, and a thick layer of foam besides.
func _bath(_thing: String, _line: String) -> void:
	var me: Node3D = main.player
	var from := me.global_transform
	var bare: String = s.State.bathing(main.st.s)
	Person.fetch(bare)
	await s._fade(1.0)
	while not Person.fetched(bare) and not s._skip:
		await s._tick
	var tub: Dictionary = _there("tub")
	var censor: Node3D = s._censor(me.height(), 0.46)
	censor.set_meta("low", 0.42)
	var foam := _foam(tub)
	if not s._skip:
		me.setup(bare, Color.WHITE, Color("35f2e0"))
		_put(me, tub.at, true)
		me.act("")
		_film(tub.cam[0], tub.cam[1])
	s._over(censor, me)
	await s._fade(0.0)
	var t := 0.0
	while t < 7.0 and not s._skip:
		if t < 2.2: # leans back and breathes out
			me.nod(-0.22)
		elif t < 5.0: # blows a handful of foam away
			me.nod(0.06)
			for side in ["Left", "Right"]:
				var x := 0.1 if side == "Left" else -0.1
				me.reach(Vector3(x, me.height() * 0.8, 0.5) + me.drop(), side)
		else:
			me.nod(-0.16)
			for side in ["Left", "Right"]:
				me.reach(null, side)
		if t > 3.4 and t < 4.6 and is_instance_valid(foam):
			_puff(foam, me)
		t += await s._tick
		s._over(censor, me)
	await s._fade_with(1.0, censor)
	for side in ["Left", "Right"]:
		me.reach(null, side)
	me.nod(0.0)
	main.dress()
	_put(me, from)
	if is_instance_valid(foam):
		foam.queue_free()
	censor.queue_free()
	s._shot = []
	s._mix = 0.0
	s._last = []
	await s._fade(0.0)

func _foam(tub: Dictionary) -> Node3D:
	var all := Node3D.new()
	main.room.add_child(all)
	all.global_position = tub.water
	var white := M.pbr(Color("f2f6f8"), 0.9, 0.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for k in 90:
		var a := dice.randf() * TAU
		var r := sqrt(dice.randf())
		var blob := M.add(all, M.sphere(0.12), white, Vector3(cos(a) * r * 1.3, 0.0, sin(a) * r * 0.5), false)
		blob.scale = Vector3(1.0, 0.7, 1.0) * dice.randf_range(0.9, 2.0)
	var steam := _steam(tub.water, 2.2, 0.2)
	steam.reparent(all)
	return all

func _puff(foam: Node3D, me: Node3D) -> void:
	var bit := M.add(foam, M.sphere(0.022), M.pbr(Color("f2f6f8"), 0.9, 0.0), Vector3.ZERO, false)
	var start: Vector3 = me.to_global(Vector3(0, me.height() * 0.83, 0.62) + me.drop())
	bit.global_position = start
	var fly := bit.create_tween()
	fly.tween_property(bit, "global_position", start + me.global_basis.z * randf_range(0.5, 1.3) + Vector3(randf_range(-0.3, 0.3), randf_range(-0.5, 0.2), randf_range(-0.3, 0.3)), 0.9)
	fly.tween_callback(bit.queue_free)

# ---------- by the glass ----------
func _scope(_thing: String, _line: String) -> void:
	var me: Node3D = main.player
	var from := me.global_transform
	var tube: Dictionary = _there("scope")
	s._film_me(0.9, 3.2)
	me.go(tube.stand)
	await s._until_there()
	me.face(tube.eye + tube.way * 4.0)
	await s._for(0.3)
	var t := 0.0
	while t < 1.5 and not s._skip:
		me.lean(tube.eye, 0.85 * smoothstep(0.0, 0.8, t))
		me.reach(me.to_local(tube.eye + tube.way * 0.4 - Vector3(0, 0.08, 0)))
		t += await s._tick
	await s._fade(1.0)
	if not s._skip and main.room:
		var rim := ColorRect.new()
		rim.name = "Scope"
		rim.set_anchors_preset(Control.PRESET_FULL_RECT)
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var look := ShaderMaterial.new()
		look.shader = preload("res://shaders/scope.gdshader")
		rim.material = look
		main.ui.add_child(rim) # under the words
		main.ui.move_child(rim, 0)
		me.lean(tube.eye, 0.0)
		var glass: Vector3 = tube.eye + tube.way * 2.4 + Vector3(0, 0.6, 0) # just outside the pane
		var found: Array = Skyline.SIGHTS.duplicate()
		found.shuffle()
		main.room.view.pass_by()
		for sight in found.slice(0, 2):
			t = 0.0
			while t < 4.4 and not s._skip and main.room:
				var there: Vector3 = main.room.view.sight(sight)
				var u := smoothstep(0.0, 1.6, t) # it swings over, and closes in
				main.cam.fov = lerpf(27.0, 17.0, u)
				var hand := Vector3(sin(t * 1.3), 0.7 * sin(t * 1.9), 0) * 2.0 + Vector3(-60, 10, 0) * (1.0 - u)
				_film(glass, there + hand)
				if t == 0.0:
					s._fade(0.0)
				if t > 1.2:
					s._say("", sight[1])
				t += await s._tick
			s._say("", "")
			await s._fade(1.0)
		rim.queue_free()
		main.cam.fov = main.FOV
	me.lean(tube.eye, 0.0)
	me.reach(null)
	_put(me, from)
	s._shot = []
	s._mix = 0.0
	s._last = []
	await s._fade(0.0)

## Two people at the window, side by side.
func _skyline(_thing: String, line: String) -> void:
	var spot: Vector3 = _there("glass")
	var out := Vector3(0, 0, -6.0)
	var mine := _stand(spot + Vector3(-0.55, 0, 0), spot + Vector3(-0.55, 0, 0) + out)
	var theirs := _stand(spot + Vector3(0.55, 0, 0), spot + Vector3(0.55, 0, 0) + out)
	if await _go_over(mine, theirs, spot + Vector3(1.3, 2.7, 4.6), spot + Vector3(0, 2.1, -1.5)):
		var them := _guest()
		var me: Node3D = main.player
		me.watch(null)
		if them:
			them.watch(null)
		await s._for(1.4)
		me.act("Point")
		await s._for(1.3)
		me.act("")
		if is_instance_valid(them):
			them.watch(me)
			s._say(s._name(), line)
			them.act("Talk")
			await s._for(maxf(2.2, line.length() * 0.05))
			s._say("", "")
		if is_instance_valid(them):
			them.act("")
			them.watch(null)
			if main.st.partner() == s.who.get("id", "-"): # hand in hand
				var t := 0.0
				while t < 2.0 and not s._skip and is_instance_valid(them):
					s._meet_hands(1.25, 0.12, 0.05)
					t += await s._tick
		await s._for(0.8)
	await _back(Transform3D())

# ---------- fish and records ----------
func _koi(_thing: String, _line: String) -> void:
	var me: Node3D = main.player
	s._face_stage()
	var pond: Dictionary = _there("pond")
	_film(pond.feed + Vector3(-2.6, 2.5, -2.0), pond.feed + Vector3(-0.1, 0.45, 0.6))
	main.room.fed = pond.feed
	await s._for(0.4)
	me.nod(0.22)
	for i in 3:
		me.reach(Vector3(-0.2, me.height() * 0.62, 0.5))
		await s._for(0.35)
		me.reach(Vector3(-0.1 + 0.15 * (i - 1), me.height() * 0.6, 1.0))
		await s._for(0.25)
		if s._skip or main.room == null:
			break
		for k in 9:
			var crumb := M.add(main.room, M.sphere(0.018), M.pbr(Color("d8a860"), 0.8, 0.0), Vector3.ZERO, false)
			crumb.global_position = me.hand()
			var to: Vector3 = pond.feed + Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.4, 0.4))
			var fall := crumb.create_tween()
			fall.tween_property(crumb, "global_position:x", to.x, 0.5)
			fall.parallel().tween_property(crumb, "global_position:z", to.z, 0.5)
			fall.parallel().tween_property(crumb, "global_position:y", to.y, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			fall.tween_interval(randf_range(1.0, 2.6))
			fall.tween_callback(crumb.queue_free)
		await s._for(0.45)
	me.reach(null)
	await s._for(2.4)
	me.nod(0.0)
	if main.room:
		main.room.fed = null
	s._shot = []

## Picks a record and dances to it. The record keeps turning, and playing, until the player leaves.
func _record(_thing: String, _line: String) -> void:
	var me: Node3D = main.player
	var from := me.global_transform
	s._face_stage()
	s._film_me(1.7, 4.2, 2.5)
	var disc := Node3D.new()
	M.add(disc, M.cylinder(0.24, 0.24, 0.01, 32), M.pbr(Color("141216"), 0.2, 0.1), Vector3.ZERO)
	M.add(disc, M.cylinder(0.08, 0.08, 0.012, 24), M.pbr(Color("ff3d8b"), 0.5, 0.0), Vector3.ZERO)
	disc.set_meta("half", Vector3(0.24, 0.02, 0.24))
	me.carry(disc, Vector3(0, me.height() * 0.62, 0.62))
	me.nod(0.16)
	await s._for(1.0)
	me.carry(disc, Vector3(0, me.height() * 0.6, 1.0))
	await s._for(0.6)
	var had: Node3D = me.let_go()
	if had:
		had.queue_free()
	if main.room == null:
		return
	main.room.music = true
	me.nod(0.0)
	me.act("Use _ press", 1.4)
	await s._for(0.8)
	me.act("")
	if not s._skip:
		var spot: Vector3 = s._dance_floor(me.global_position)
		me.go(spot)
		await s._until_there()
		var side: Vector3 = s._open_side(spot)
		me.face(spot + side * 5.0)
		s._shot = [spot + side * main.clear_view(spot + Vector3(0, 2, 0), side, 4.6) + Vector3(0, 2.4, 0), spot + Vector3(0, 1.6, 0)]
		var beats := 0.0
		while beats < 18.0 and not s._skip:
			me.dance(main.clock.beat, ["Groove", "Step touch", "Hands up"])
			beats += (await s._tick) * s.Dance.TEMPO
	me.act("")
	me.go(from.origin)
	s._shot = []
	await s._until_there()

# ---------- a party ----------
## thing: the ids of those who come, with commas between them.
func _party(thing: String, _line: String) -> void:
	var me: Node3D = main.player
	var from := me.global_transform
	s._say("", "You send one message. Everybody is already on their way.")
	me.act("Phone call")
	var crowd: Array = main.Venues.NPCS.filter(func(c): return c.id in thing.split(","))
	for c in crowd:
		Person.fetch(c.id)
	await s._for(1.6)
	me.act("")
	await s._fade(1.0)
	s._say("", "")
	while not s._skip and not crowd.all(func(c): return Person.fetched(c.id)):
		await s._tick
	var guests := []
	var floor_: Vector3 = _there("party") if main.room else Vector3.ZERO
	if not s._skip and main.room:
		main.room.music = true
		for i in crowd.size():
			var p: Node3D = Person.new()
			main.room.welcome(p)
			p.setup(crowd[i].id, Color(crowd[i].j), Color("ffc04d"))
			main.traffic._no_gi(p)
			var a := lerpf(-1.25, 1.25, (i + 0.5) / crowd.size())
			var at := floor_ + Vector3(sin(a) * 3.1, 0, -cos(a) * 1.7 + 0.4)
			_put(p, _stand(at, floor_ + Vector3(0, 0, 3.2)))
			guests.append(p)
		_put(me, _stand(floor_ + Vector3(0, 0, 0.6), floor_ + Vector3(0.6, 0, 6.0)))
		_film(floor_ + Vector3(3.2, 2.9, 4.4), floor_ + Vector3(-0.2, 1.5, -0.7))
	await s._fade(0.0)
	var moves := ["Groove", "Step touch", "Hands up"]
	var beats := 0.0
	while beats < 20.0 and not s._skip and guests:
		me.dance(main.clock.beat, moves)
		for i in guests.size():
			if is_instance_valid(guests[i]):
				guests[i].dance(main.clock.beat, [moves[(i + 1) % 3], moves[i % 3]], i % 2)
		if beats > 10.0:
			s._shot = [floor_ + Vector3(3.2 - (beats - 10.0) * 0.4, 2.9, 4.4), floor_ + Vector3(-0.2, 1.5, -0.7)]
		beats += (await s._tick) * s.Dance.TEMPO
	var all: Array = guests.filter(func(p): return is_instance_valid(p))
	if not s._skip and all: # glasses up
		s._say("", "To the view. And to whoever is paying for it. You.")
		for p in all + [me]:
			p.act("")
			p.hold(s._thing("glass"))
			p.reach(Vector3(-0.2, p.height() * 0.98, 0.55))
		await s._for(1.2)
		main.audio.beep(1760, 0.25)
		await s._for(0.6)
		for p in all:
			if is_instance_valid(p):
				s._sip(p, 1)
		await s._sip(me, 1)
		await s._for(0.4)
		s._say("", "")
	await s._fade(1.0)
	for p in guests:
		if is_instance_valid(p):
			main.room.dismiss(p)
	me.act("")
	me.reach(null)
	_drop(me, "Right")
	if main.room:
		_put(me, from)
	s._shot = []
	s._mix = 0.0
	s._last = []
	await s._fade(0.0)
