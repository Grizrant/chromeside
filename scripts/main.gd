extends Node3D
## Ties the city, rules, interface and camera together.

const M = preload("res://scripts/mesh_lib.gd")
const City = preload("res://scripts/city.gd")
const Districts = preload("res://scripts/districts.gd")
const Weather = preload("res://scripts/weather.gd")
const Traffic = preload("res://scripts/traffic.gd")
const Audio = preload("res://scripts/audio.gd")
const State = preload("res://scripts/state.gd")
const Venues = preload("res://scripts/venues.gd")
const UI = preload("res://scripts/ui.gd")
const Person = preload("res://scripts/character.gd")
const Scenes = preload("res://scripts/scenes.gd")
const Interior = preload("res://scripts/interior.gd")
const Wire = preload("res://scripts/wire.gd")
const Games = preload("res://scripts/minigames.gd")
const Dance = preload("res://scripts/dance.gd")
const Business = preload("res://scripts/business.gd")
const Logbook = preload("res://scripts/logbook.gd")
const Rescue = preload("res://scripts/rescue.gd")

const FOV := 58.0
var city: City
var weather: Weather
var traffic: Traffic
var audio: Audio
var st: State
var book := Logbook.new()
var venues: Venues
var ui: UI
var scenes: Scenes
var cam: Camera3D
var player: Person
var contacts: Array = []
var seekers: Array = [] # like the contacts: see _call_seekers
var clock := Dance.Beat.new() # of the music
var beacon: MeshInstance3D

## The room the player is in, or null outside. `_street` is where they come back out.
var room: Interior
var room_id := ""
var _street := Vector3.ZERO
var _shade: ColorRect
var _moving := false

var playing := false
var yaw := 0.0
var pitch := 0.36
var dist := 12.0
var near := {}
var _focus := Vector3.ZERO
var _cam_dist := 12.0
var _shake := 0.0
var _vel := Vector3.ZERO
var district := ""
var _place_t := 0.0
var _enclosed := 0.0
var _muffled := false
var _hud_t := 0.0
var _save_t := 0.0
var _t := 0.0
var _drag := false
## Keys turn the player and walk forward and back; the camera comes round behind. A look around holds it off until the next step.
const TURN := 2.9 # radians a second
const BACKWARD := 3.0 # metres a second
const FOLLOW := 7.0
var _turning := 0.0 # radians a second, up to TURN
var _follow := 1.0

func _ready() -> void:
	if Rescue.switch():
		set_process(false)
		get_tree().quit()
		return
	OS.add_logger(Rescue.new(book))
	get_tree().auto_accept_quit = false # see quit_game
	_limit_frames(true)
	book.open()
	print("Display: %s, v-sync mode %d, frame cap %d" % [DisplayServer.get_name(), DisplayServer.window_get_vsync_mode(), Engine.max_fps])
	randomize()
	_restore_window()
	st = State.new()
	book.loading("sound")
	audio = Audio.new()
	add_child(audio)
	audio.build()
	book.loading("city")
	city = City.new()
	city.font = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	add_child(city)
	city.build()
	weather = Weather.new()
	add_child(weather)
	weather.build()
	weather.thunder.connect(func(delay: float):
		if playing: # the title screen shows the storm without its noise
			audio.thunder(delay))
	book.loading("traffic and people")
	traffic = Traffic.new()
	add_child(traffic)
	traffic.build(audio.hum, city)
	_build_contacts()
	book.loading("menus")
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 0.3
	cam.far = 900.0
	add_child(cam)
	beacon = M.add(self, M.cylinder(1.6, 1.6, 60), city._beam_mat(Color(1.0, 0.5, 0.2, 0.22)), Vector3.ZERO, false)
	beacon.visible = false
	venues = Venues.new(self, st)
	scenes = Scenes.new()
	scenes.main = self
	add_child(scenes)
	var saved := State.load_save()
	weather.apply_quality(0 if Rescue.failed_before() else int(saved.get("quality", _first_quality())))
	ui = UI.new()
	ui.main = self
	ui.choice.q = weather.quality # before the title screen is built, which marks it
	add_child(ui)
	ui.build()
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_shade)
	st.notice.connect(ui.toast)
	book.note("Save: %s" % _life(saved))
	book.loading("first picture")
	city.kit.set_reach(weather.quality)
	ui.show_title(saved)

## High, or Low where the graphics share the memory and the power of the processor.
func _first_quality() -> int:
	var slow := [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU]
	return 0 if RenderingServer.get_video_adapter_type() in slow else 2

func _build_contacts() -> void:
	for c in Venues.NPCS:
		contacts.append(_stand(c, c.id, Color(2.0, 1.5, 0.6)))

## Somebody with a name over their head who stands about at a spot in the city.
func _stand(c: Dictionary, model: String, hue: Color) -> Dictionary:
	var p = Person.new()
	add_child(p)
	p.setup(model, Color(c.j), Color("ffc04d"))
	p.position = Vector3(c.x, 0, c.z)
	var l := Label3D.new()
	l.text = c.n.to_upper()
	l.font = city.font
	l.font_size = 64
	l.pixel_size = 0.008
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = hue
	l.outline_size = 14
	l.position.y = 3.55
	p.add_child(l)
	traffic._no_gi(p)
	return {"data": c, "node": p, "target": p.position, "wait": randf_range(1, 4), "met": false, "hush": 0.0}

## People who might join The Last Order are out in the streets while the player leads it, until they have joined.
func _call_seekers() -> void:
	var want: Array = Interior.Order.PEOPLE.keys().filter(func(id): return st.leads() and not Interior.Order.has(st.s, id))
	for c in seekers.duplicate():
		if not c.data.id in want:
			seekers.erase(c)
			c.node.queue_free()
	for id in want:
		if not seekers.any(func(c): return c.data.id == id):
			var p: Dictionary = Interior.Order.PEOPLE[id]
			seekers.append(_stand(p.merged({"id": id}), p.model, Color(2.0, 0.85, 0.4)))

# ---------- starting and stopping ----------
func _spawn() -> void:
	if player:
		player.queue_free()
	player = Person.new()
	add_child(player)
	# saves from before the choice existed have no look
	_dress()
	traffic._no_gi(player)
	player.position = city.free_spot(Vector3(st.s.x, 0, st.s.z))
	player.rotation.y = PI
	_vel = Vector3.ZERO
	weather.flashes = effects_on()

## The body and clothes that the save asks for. Older saves lack the later keys.
func _dress() -> void:
	player.setup(State.model(st.s), State.top_colour(st.s), Color("35f2e0"), State.low_colour(st.s))

## Puts the player's own clothes back on.
func dress() -> void:
	_dress()
	traffic._no_gi(player)

## Changes the character of the life being played, on the spot.
func set_look(look: String) -> void:
	st.s.look = look
	save()
	_dress()
	traffic._no_gi(player)

## Puts something on or dyes it: see State.dressed.
func wear(what: String) -> void:
	st.s = State.dressed(st.s, what)
	save()
	_dress()
	traffic._no_gi(player)

func _begin() -> void:
	district = ""
	leave_room()
	_show_city(true)
	_spawn()
	playing = true
	book.note("Playing: %s. Graphics %s, minigames %s, effects %s, sound %s" % [_life(st.s), Logbook.LEVELS[weather.quality], _on(st.games_on()), _on(effects_on()), _on(not audio.muted)])
	yaw = 0.0
	_focus = player.position
	var inside: String = st.s.get("in", "")
	if inside and has_room(inside):
		enter_room(inside)
	ui.close_sheet()
	ui.show_hud()
	ui.refresh()
	save()

## A life in a few words for the log, without its name.
func _life(s: Dictionary) -> String:
	if s.is_empty():
		return "none"
	return "day %d, %02d:%02d, %d credits%s" % [s.day, int(s.min) / 60, int(s.min) % 60, s.cr, " (from the copy: the newest save is damaged)" if State.rescued else ""]

func _on(yes: bool) -> String:
	return "on" if yes else "off"

## Where the player is, for the log.
func _whereabouts() -> String:
	if not playing:
		return "title screen"
	if room is Wire:
		return "Chromewire, " + Interior.WireMap.title(room.district)
	if room:
		return "%s (%s)" % [room.kind, room_id]
	return "street, " + Districts.LIST[Districts.of(player.position)].n

func new_life() -> void:
	var n: String = ui.name_edit.text.strip_edges()
	st.fresh(n if n else "Nyx", ui.choice.bg, ui.choice.jk, ui.choice.look, ui.choice.fit)
	st.s.hair = ui.choice.hair
	st.s.hc = ui.choice.hc
	st.s.quality = weather.quality
	_begin()
	ui.toast("Welcome to Lumina Nova. Your Home Pod is just ahead. Rent is %d¢ on day 4." % State.RENT)

func continue_life() -> void:
	var d := State.load_save()
	if not d.is_empty():
		st.s = d
		if d.get("job", {}) and not City.is_address(d.job.to):
			d.job = {}
		var moved := int(d.get("city", 0)) < State.CITY
		if moved: # a parcel was timed for the old addresses
			d.job = {}
			d.city = State.CITY
		if Rescue.failed_before() or ui.graphics_picked: # picked on the title screen just now
			d.quality = weather.quality
		weather.apply_quality(int(d.get("quality", 2)))
		city.kit.set_reach(weather.quality)
		_begin()
		if moved:
			ui.toast("Your Home Pod is at the Docks now, with all your things in it. Most other places moved out of the Plaza too: N opens the map.")

func to_title() -> void:
	save()
	playing = false
	leave_room()
	ui.close_sheet()
	ui.show_title(State.load_save())

var _quitting := false

func quit_game() -> void:
	if _quitting:
		return
	_quitting = true
	print("Quitting")
	save()
	book.close("by the player")
	# sounds that still play at the very end are left over in memory: stop them, and let the mixer notice
	for kind in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for p in find_children("*", kind, true, false):
			p.stop()
	set_process(false)
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()

func save() -> void:
	if playing and player:
		# always a spot on the street, so that older versions of the game can load it too
		st.s.x = street_pos().x
		st.s.z = street_pos().z
		st.s["in"] = room_id
		book.saved(st.save())

# ---------- buildings ----------
func has_room(id: String) -> bool:
	return City.PLACES.has(id) or city.doors.has(id) or id.ends_with(BACK) and city.doors.has(_front(id)) and st.leads()

## The rooms behind the hall of The Last Order have the address of its door with this at the end.
const BACK := "/back"

func _front(id: String) -> String:
	return id.trim_suffix(BACK)

## Where the player is on the city map, also while they are indoors.
func street_pos() -> Vector3:
	return _street if room else player.position

func enter_room(id: String) -> void:
	var from := room_id
	leave_room()
	var night: bool = st.s.min >= 1140 or st.s.min < 240
	room = Interior.new()
	room.st = st
	var wire: String = Interior.WireMap.home(id if City.PLACES.has(id) else city.doors[_front(id)].room)
	room.awake = wire != "" and st.woken(wire)
	add_child(room)
	if City.PLACES.has(id):
		_street = City.door(id)
		room.build(id, Color(City.PLACES[id].c), hash(id), city.font, city, night, st.s.loft)
	else:
		var d: Dictionary = city.doors[_front(id)]
		_street = d.pos
		room.flock = st.flock() if st.leads() else 0
		room.build("cloister" if id.ends_with(BACK) else d.room, d.color, d.seed, city.font, city, night, st.owns(d.room))
	room_id = id
	room.make_env(weather.env)
	cam.environment = room.env
	weather.indoors = true
	_show_city(false)
	player.position = Interior.SPOT + room.spawn
	player.rotation.y = PI
	yaw = 0.0
	pitch = 0.3
	_vel = Vector3.ZERO
	_focus = player.position
	if from == id + BACK: # out of the door at the back of the hall
		for s in room.stations:
			if s.has("to"):
				player.position = s.pos
				player.rotation.y = 0.0
				yaw = PI
				_focus = s.pos
	_cam_dist = 4.0

## The door nearest to the player that leads to a kind of room, or "".
func nearest(kind: String) -> String:
	if City.PLACES.has(kind):
		return kind
	var best := ""
	var closest := INF
	for id in city.doors:
		if city.doors[id].room == kind:
			var d: float = city.doors[id].pos.distance_to(street_pos())
			if d < closest:
				closest = d
				best = id
	return best

func leave_room() -> void:
	if room == null:
		return
	if scenes.other or scenes.stage:
		ui.close_sheet() # whoever or whatever the player was busy with stays behind
	room.queue_free()
	room = null
	cam.environment = null
	weather.indoors = false
	_show_city(true)
	if player:
		player.visible = true
		player.position = city.free_spot(_street)
		_focus = player.position
		_vel = Vector3.ZERO
		# step out with the door behind you
		var out := Vector3(0, 0, 1)
		if city.doors.has(_front(room_id)):
			out = city.doors[_front(room_id)].out
		player.rotation.y = atan2(out.x, out.z)
		yaw = atan2(-out.x, -out.z)
	room_id = ""

func _show_city(on: bool) -> void:
	for k in city.notices if on else {}:
		for i in 2:
			city.notices[k][i].visible = st.owns(k) == (i == 1)
	city.visible = on
	traffic.visible = on
	if on:
		_call_seekers()
	for c in contacts + seekers:
		c.node.visible = on

## Fades out, goes through the door, fades back in. An empty id means out to the street.
func go_through(id: String) -> void:
	if _moving:
		return
	_moving = true
	audio.beep(320 if id else 240, 0.09)
	var t := create_tween()
	t.tween_property(_shade, "color:a", 1.0, 0.18)
	await t.finished
	if playing:
		if id:
			enter_room(id)
		else:
			leave_room()
		save()
	# one drawn frame in the dark hides the room being set up
	await get_tree().process_frame
	await get_tree().process_frame
	t = create_tween()
	t.tween_property(_shade, "color:a", 0.0, 0.25)
	_moving = false

## The same room again once it belongs to the player: the agent and the sign are gone, and everything in it can be used.
func move_in(words: String) -> void:
	if _moving:
		return
	_moving = true
	ui.close_sheet()
	var t := create_tween()
	t.tween_property(_shade, "color:a", 1.0, 0.35)
	await t.finished
	if playing and room:
		var at := player.position
		var turn := [player.rotation.y, yaw, pitch]
		enter_room(room_id)
		player.position = at
		player.rotation.y = turn[0]
		yaw = turn[1]
		pitch = turn[2]
		_focus = at
		save()
		ui.toast(words)
	await get_tree().create_timer(0.3).timeout
	t = create_tween()
	t.tween_property(_shade, "color:a", 0.0, 0.5)
	_moving = false

## From a table with a terminal down into the Chromewire. `misses` at the lock have cost time already. The street and the save stay as they are:
## the body is still in that room.
func dive(misses: int) -> void:
	if _moving or room == null:
		return
	_moving = true
	ui.close_sheet()
	st.pass_time(30)
	st.add_need("energy", -10)
	audio.beep(180, 0.4)
	var t := create_tween()
	t.tween_property(_shade, "color:a", 1.0, 0.3)
	await t.finished
	if playing and room:
		var d := Interior.WireMap.home(room.kind)
		_into_wire(d, "exit", {"loot": [], "clocks": {d: Wire.TRACE - misses * Wire.MISS}})
		room.explain()
	await get_tree().process_frame
	await get_tree().process_frame
	t = create_tween()
	t.tween_property(_shade, "color:a", 0.0, 0.35)
	_moving = false

## Through a gate into the next district of the Chromewire, or back. The trace there has to start again; the one left behind waits.
func cross(from: String, to: String, run: Dictionary) -> void:
	if _moving:
		return
	_moving = true
	audio.beep(740, 0.4)
	var t := create_tween()
	t.tween_property(_shade, "color:a", 1.0, 0.3)
	await t.finished
	if playing and room is Wire:
		var first := not st.woken(to)
		var known: bool = run.clocks.has(to)
		st.wake(to)
		_into_wire(to, "gate:" + from, run)
		if first:
			ui.toast("You are under %s. The terminal at %s is awake now: from there you can come straight in." % [Interior.WireMap.title(to), Interior.WireMap.DISTRICTS[to].door])
		if not known: # the trace starts anew here
			room.explain()
		save()
	await get_tree().process_frame
	await get_tree().process_frame
	t = create_tween()
	t.tween_property(_shade, "color:a", 0.0, 0.35)
	_moving = false

func _into_wire(d: String, from: String, run: Dictionary) -> void:
	var old := room
	remove_child(old) # now, so that it does not switch off the player's glow afterwards
	old.queue_free()
	var wire := Wire.new()
	room = wire
	add_child(wire)
	wire.lay(self, d, from, run)
	wire.make_env(weather.env)
	cam.environment = wire.env
	wire.glow(player)
	player.position = Interior.SPOT + wire.spawn
	player.rotation.y = wire.facing
	yaw = player.rotation.y + PI
	pitch = 0.3
	_vel = Vector3.ZERO
	_focus = player.position
	_cam_dist = dist
	ui._banner_time = 0.0 # the panel of the Chromewire is there now
	ui._banner.modulate.a = 0.0

## Out of the Chromewire and back to the table the player came from.
func surface(loot: Array, traced: bool) -> void:
	if _moving:
		return
	_moving = true
	audio.beep(110 if traced else 520, 0.4, traced)
	var t := create_tween()
	t.tween_property(_shade, "color:a", 1.0, 0.3)
	await t.finished
	if playing and room is Wire:
		enter_room(room_id)
		for s in room.stations:
			if s.picks == Venues.WIRE_PICK:
				player.position = s.pos
				player.rotation.y = s.face
				yaw = player.rotation.y + PI
				_focus = player.position
		ui.toast(venues.surfaced(loot, traced))
		ui.refresh()
		save()
	await get_tree().process_frame
	t = create_tween()
	t.tween_property(_shade, "color:a", 0.0, 0.35)
	_moving = false

## Takes the metro to another district.
func travel(id: String) -> void:
	if _moving:
		return
	_moving = true
	ui.close_sheet()
	st.s.cr -= venues.fare()
	book.note("Metro to " + Districts.LIST[id].n)
	audio.beep(520, 0.2)
	var t := create_tween()
	t.tween_property(_shade, "color:a", 1.0, 0.35)
	await t.finished
	if playing:
		st.pass_time(15)
		player.position = city.free_spot(Districts.metro(id) + Vector3(0, 0, 1.6))
		player.rotation.y = 0.0
		yaw = PI
		_focus = player.position
		_vel = Vector3.ZERO
		save()
	await get_tree().create_timer(0.5).timeout
	audio.beep(660, 0.2)
	t = create_tween()
	t.tween_property(_shade, "color:a", 0.0, 0.5)
	_moving = false

## Notices which district the player is in: its name, its air and its sound.
func _update_district() -> void:
	var id := Districts.of(street_pos()) if playing else "C"
	var d: Dictionary = Districts.LIST[id]
	weather.haze = Color(d.haze)
	weather.thick = d.thick
	weather.ashy = d.get("ash", false)
	audio.place = d.sound
	if not playing or id == district:
		return
	district = id
	ui.banner(d.n, Color(d.c))
	if not st.s.has("seen"): # lives from before the city grew
		st.s.seen = {}
	if not st.s.seen.has(id):
		st.s.seen[id] = true
		if venues.seen_all():
			ui.toast("You have seen every district. The metro is free for you from now on.")
			audio.beep(880, 0.3)

func set_quality(q: int) -> void:
	book.note("Graphics: " + Logbook.LEVELS[q])
	weather.apply_quality(q)
	city.kit.set_reach(weather.quality)
	if room:
		room.make_env(weather.env)
		cam.environment = room.env
	if not st.s.is_empty():
		st.s.quality = q
		save()

## The game starts in fullscreen (project.godot), unless the player chose a window on this computer.
const WINDOW_FILE := "user://window.cfg"

func _restore_window() -> void:
	var f := ConfigFile.new()
	if f.load(WINDOW_FILE) == OK and f.get_value("window", "windowed", false):
		_go_windowed()

## A window in the middle of the screen the game is on: 1600 by 900, or less on a small screen.
func _go_windowed() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var area := DisplayServer.screen_get_usable_rect()
	var size := Vector2i(1600, 900).min(area.size * 9 / 10)
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(area.position + (area.size - size) / 2)

func toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full:
		_go_windowed()
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var f := ConfigFile.new()
	f.set_value("window", "windowed", full)
	f.save(WINDOW_FILE)

## V-sync is off on Linux (project.godot): with it on, drawing to a hidden window can block the game
## for good. A frame cap keeps the graphics card from running flat out instead.
func _limit_frames(focused: bool) -> void:
	var refresh := DisplayServer.screen_get_refresh_rate()
	Engine.max_fps = (ceili(refresh) if refresh > 0.0 else 120) if focused else 30

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			quit_game()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_limit_frames(true)
			print("Window focused, frame cap %d" % Engine.max_fps)
			book.note("Window focused, frame cap %d" % Engine.max_fps)
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_limit_frames(false)
			print("Window lost focus, frame cap %d" % Engine.max_fps)
			book.note("Window lost focus, frame cap %d" % Engine.max_fps)

func _exit_tree() -> void:
	book.close("without the Quit button") # does nothing after quit_game

# ---------- actions ----------
func open_goals() -> void:
	ui.open_sheet(venues.goals)

func start_game(id: String) -> void:
	if not st.games_on(): # the same costs, and an ordinary result straight away
		book.note("Without playing: " + id)
		scenes.part(false)
		var g := Games.create(id, self)
		g.setup()
		g.auto()
		g.free()
		return
	ui.show_game(Games.create(id, self))

func finish_game(head: String, text: String, good: bool, back: String) -> void:
	audio.beep(880 if good else 150, 0.3, not good)
	if not good:
		shake(0.4)
	ui.game = null
	ui.open_sheet(func(): return {"title": head, "text": text, "acts": [{"label": "Back", "info": "", "why": "", "run": func(): ui.open_sheet(venues.menu.bind(back))}]})
	ui.refresh()
	save()

func after_action() -> void:
	if not playing:
		return
	if ui.game == null:
		_check_collapse()
	ui.refresh()
	save()

func shake(amount: float) -> void:
	if not effects_on():
		return
	_shake = maxf(_shake, amount)
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, amount * 0.6, amount, 0.2)

## Camera shake, controller rumble and lightning. Saves without the setting have them on.
func effects_on() -> bool:
	return st.s.get("fx", true)

func toggle_games() -> void:
	st.s.mini = not st.games_on()
	save()
	ui.open_settings()

func toggle_effects() -> void:
	st.s.fx = not effects_on()
	weather.flashes = st.s.fx
	save()
	ui.open_settings()

func interact() -> void:
	if near.is_empty() or ui.sheet_open() or _moving or scenes.active:
		return
	if near.has("contact"):
		for c in contacts:
			if c.data == near.contact:
				_talk_to(c.node, c.data, venues.contact.bind(c.data))
	elif near.has("station") and near.station.has("wire"):
		room.use(near.station.wire)
	elif near.has("station") and near.station.has("to"):
		if st.leads():
			go_through(room_id + BACK)
		else:
			ui.toast("Staff only. Whoever holds the golden ladle may go in.")
	elif near.has("member"):
		var one: Dictionary = near.member
		_talk_to(one.node, Interior.Order.PEOPLE[one.member].merged({"id": one.member}), venues.desk.member.bind(one.member))
	elif near.has("seeker"):
		var c: Dictionary = near.seeker
		_talk_to(c.node, c.data, venues.desk.recruit.bind(c.data.id))
	elif near.has("station"):
		var menu := venues.station.bind(room_id if City.PLACES.has(room_id) else room.kind, near.station.picks)
		var server := room.server(near.station.pos)
		if near.station.has("stage"):
			scenes.stage = near.station.stage
			if scenes.stage.kind == "wardrobe":
				scenes.pose()
			elif scenes.stage.kind == "table":
				room.join_table(scenes.stage.table, self)
			ui.open_sheet(venues.wardrobe if scenes.stage.kind == "wardrobe" else menu)
		elif server and menu.call().acts.any(func(a): return a.has("scene")):
			_talk_to(server, {}, menu)
		else:
			ui.open_sheet(menu)
	elif near.has("metro"):
		ui.open_sheet(venues.metro.bind(near.metro))
	elif near.has("sight"):
		scenes.stage = {"kind": "solo"}
		ui.open_sheet(venues.sight.bind(near.sight))
	elif near.has("vendor"):
		var v: Dictionary = near.vendor
		scenes.stage = {"kind": "solo", "look": Vector3(v.at.origin.x, 0, v.at.origin.z), "stand": v.pos, "machine": v.at}
		ui.open_sheet(venues.vending.bind(v.kind))
	elif near.has("exit"):
		go_through(_front(room_id) if room_id.ends_with(BACK) else "")
	elif near.has("place"):
		go_through(near.place)
	else:
		go_through(near.door)

## Steps up to someone, says hello, and then opens the menu.
func _talk_to(person: Node3D, data: Dictionary, menu: Callable) -> void:
	await scenes.meet(person, data)
	if playing and scenes.other == person and not scenes.leaving:
		ui.open_sheet(menu)

## Somebody left standing for a while looks about, instead of staring ahead.
func _fidget(dt: float, busy: bool) -> void:
	if busy:
		if _bored > 8.0:
			player.stop("Look around")
		_bored = 0.0
		return
	var was := _bored
	_bored += dt
	if was < 8.0 and _bored >= 8.0:
		player.act("Look around", 0.9, 0.6)
	elif _bored >= 14.5:
		player.stop("Look around")
		_bored = -6.0

var _bored := 0.0

func _check_collapse() -> void:
	if st.s.energy > 0 and st.s.food > 0:
		return
	var why := "hunger" if st.s.food <= 0 else "exhaustion"
	var fee := mini(int(st.s.cr), 100)
	st.s.cr -= fee
	st.s.job = {}
	st.pass_time(360, true)
	st.s.energy = 55.0
	st.s.food = 50.0
	st.add_need("fun", -20)
	leave_room()
	var d := City.door("home")
	player.position = d + Vector3(0, 0, 4)
	_focus = player.position
	ui.close_sheet()
	ui.toast("You passed out from %s. A clinic patched you up for %d credits." % [why, fee])

# ---------- input ----------
func _unhandled_input(e: InputEvent) -> void:
	if scenes.active and not (e is InputEventKey and e.keycode == KEY_F11):
		_drag = false
		if (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_SPACE, KEY_E, KEY_ESCAPE, KEY_ENTER]) \
				or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventJoypadButton and e.pressed):
			scenes.skip()
		return
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_drag = e.pressed
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist = clampf(dist - 1.0, 5.0, 26.0)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist = clampf(dist + 1.0, 5.0, 26.0)
	elif e is InputEventMouseMotion and _drag and playing and not ui.sheet_open():
		yaw -= e.relative.x * 0.005
		_follow = 0.0
		pitch = clampf(pitch + e.relative.y * 0.0035, 0.06, 1.25)
	elif e is InputEventKey and e.pressed:
		if e.keycode == KEY_F11:
			toggle_fullscreen()
		elif not playing:
			if e.keycode == KEY_ESCAPE:
				ui.make_life(false)
			return
		elif e.keycode == KEY_ESCAPE:
			if ui.sheet_open():
				ui.close_sheet()
			else:
				ui.open_settings()
		elif not ui.waiting.is_empty() and e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			if not e.echo:
				ui.begin_game()
		elif ui.game:
			if not e.echo:
				ui.game.key(e.keycode)
		elif e.echo:
			return
		elif e.keycode == KEY_M:
			audio.toggle_mute()
		elif e.keycode == KEY_N:
			if ui.sheet_open():
				ui.close_sheet()
			else:
				ui.open_map()
		elif e.keycode == KEY_TAB:
			if not ui.sheet_open():
				open_goals()
		elif e.keycode == KEY_E:
			interact()
	elif e is InputEventJoypadButton and e.pressed and playing:
		if e.button_index == JOY_BUTTON_A:
			interact()
		elif e.button_index == JOY_BUTTON_B:
			ui.close_sheet()

## The keys: y is forward and back, x is how far to turn, to the right.
func _key_axis() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y += 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1
	return v

## The left stick, which points where to go on the screen.
func _stick_axis() -> Vector2:
	var v := Vector2.ZERO
	for pad in Input.get_connected_joypads():
		var stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), -Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if stick.length() > 0.2:
			v += stick
	return v.limit_length(1.0)

# ---------- loop ----------
func _process(dt: float) -> void:
	book.frame(not _moving, Engine.max_fps > 30)
	book.at(_whereabouts())
	dt = minf(dt, 0.05)
	_t += dt
	ui.update(dt)
	clock.step(dt, audio.beats())
	scenes.update(dt)
	traffic.player = player if playing else null
	if room:
		if room.show:
			room.show.music = audio.beats()
		room.beat = clock.beat
		room.update(dt, player, scenes.other)
		if room.view:
			room.view.update(dt, weather.sky_mat)
	else:
		city.animate(_t)
		traffic.update(dt)
		_update_contacts(dt)
	var hour := 22.0
	var raining := true
	var focus := Vector3.ZERO
	if playing:
		hour = st.s.min / 60.0
		raining = st.s.weather
		_update_player(dt)
		focus = player.position
		_update_camera(dt)
	else:
		var a := _t * 0.04 + 0.5
		cam.position = Vector3(sin(a) * 58.0, 24.0, cos(a) * 58.0)
		cam.look_at(Vector3(0, 7, 0))
	var title := not playing
	weather.cam_attr.dof_blur_far_enabled = title
	weather.cam_attr.dof_blur_far_distance = 85.0
	weather.cam_attr.dof_blur_far_transition = 50.0
	_update_district()
	traffic.hour = hour
	weather.update(dt, hour, raining, focus)
	var club := street_pos().distance_to(City.door("club")) if playing else 100.0
	_place_t -= dt
	if _place_t <= 0.0:
		_place_t = 0.2
		if room:
			_enclosed = 0.45
			_muffled = room_id != "club"
		else:
			_enclosed = city.enclosure(focus) if playing else 0.0
			_muffled = club < 45.0 and city.walled_off(focus, City.door("club"))
	if playing and district == "R" and club > 19.0: # there is always a beat behind some wall here
		club = 19.0
		_muffled = true
	if room and (room.show or room.music): # the band plays at any hour, and so does a record
		club = 0.0
		_muffled = false
		hour = 22.0
	audio.update(dt, raining and playing, hour, club, _enclosed, _muffled, room != null)

func _update_contacts(dt: float) -> void:
	for c in contacts + seekers:
		var n: Node3D = c.node
		var d: Dictionary = c.data
		var speed := 0.0
		if n == scenes.other:
			n.animate(dt, n.walk_on(dt))
			c.met = true
			c.hush = 40.0
			continue
		c.hush -= dt
		var close: bool = playing and player and n.position.distance_to(player.position) < (6.0 if c.met else 5.0)
		if close != c.met:
			c.met = close
			n.watch(player if close else null)
			if close and c.hush <= 0.0:
				n.act("Wave")
				c.hush = 40.0
			elif close:
				n.act("")
		if n.doing() == "Wave" and c.hush < 38.4 and c.hush > 0.0:
			n.act("")
		if close:
			var to := player.position - n.position
			n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), 1.0 - exp(-dt * 8.0))
		elif c.wait > 0:
			c.wait -= dt
			if n.doing() == "" and c.wait > 2.0:
				n.act(d.does)
				if d.does in Dance.MOVES:
					n.in_time(clock.beat / Dance.TEMPO)
		else:
			var to: Vector3 = c.target - n.position
			if to.length() < 0.3:
				c.wait = randf_range(4, 12)
				var nx: float = d.x + randf_range(-4, 4)
				var nz: float = d.z + randf_range(-2, 2)
				if not city.blocked(nx, nz, 0.8):
					c.target = Vector3(nx, 0, nz)
			else:
				n.position += to.normalized() * dt * 2.0
				n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), 1.0 - exp(-dt * 8.0))
				speed = 2.0
				n.act("")
		n.animate(dt, speed)

func _update_player(dt: float) -> void:
	var s := st.s
	var speed := 0.0
	var menu := ui.sheet_open() or _moving or scenes.active
	var delivered := [] # to where, with how much time left, and what to say about it
	for pad in Input.get_connected_joypads():
		var look := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		if look.length() > 0.2 and not menu:
			yaw -= look.x * dt * 2.6
			_follow = 0.0
			pitch = clampf(pitch + look.y * dt * 1.8, 0.06, 1.25)
	if not menu:
		var i := _stick_axis()
		var keys := _key_axis()
		var want := Vector3.ZERO
		_turning = move_toward(_turning, -keys.x * TURN, dt * (16.0 if keys.x else 24.0))
		player.rotation.y = wrapf(player.rotation.y + _turning * dt, -PI, PI)
		if keys != Vector2.ZERO and not _drag:
			_follow = move_toward(_follow, 1.0, dt * 1.5)
			yaw = lerp_angle(yaw, player.rotation.y + PI, 1.0 - exp(-dt * FOLLOW * _follow))
		elif absf(angle_difference(yaw, player.rotation.y + PI)) < 0.6 and _follow >= 1.0 and i.length() <= 0.12:
			yaw = lerp_angle(yaw, player.rotation.y + PI, 1.0 - exp(-dt * FOLLOW)) # the last of a turn
		var sprint := Input.is_key_pressed(KEY_SHIFT)
		if keys.y or i.length() > 0.12:
			var top: float = (15.0 if sprint else 8.5) * (1.35 if s.ware.has("legs") else 1.0) * (1.0 + s.sk.body * 0.02) * (0.6 if s.energy < 12 else 1.0)
			if room and not room is Wire:
				top = minf(top * 0.7, 8.0)
			if keys.y:
				var ahead := Vector3(sin(player.rotation.y), 0, cos(player.rotation.y))
				want = ahead * top if keys.y > 0.0 else -ahead * minf(top, BACKWARD)
			else:
				want = Vector3(-sin(yaw) * i.y + cos(yaw) * i.x, 0, -cos(yaw) * i.y - sin(yaw) * i.x) * top
		# a short run-up and a quicker stop, instead of switching speed on and off
		_vel = _vel.move_toward(want, dt * (55.0 if want != Vector3.ZERO else 75.0))
		if _vel.length() > 0.05:
			var move := _vel * dt
			var p := player.position
			if not _blocked(p.x + move.x, p.z):
				p.x += move.x
			else:
				_vel.x = 0.0
			if not _blocked(p.x, p.z + move.z):
				p.z += move.z
			else:
				_vel.z = 0.0
			player.position = p
			speed = _vel.length()
			if keys.y < 0.0:
				speed = -speed
			elif want != Vector3.ZERO and not keys.y:
				player.rotation.y = lerp_angle(player.rotation.y, atan2(want.x, want.z), 1.0 - exp(-dt * 14.0))
			if sprint and want != Vector3.ZERO and keys.y >= 0.0:
				st.add_need("energy", -dt * 0.12)
		if not room is Wire: # a run costs its half hour at once
			st.pass_time(dt * 1.5)
		if not s.job.is_empty() and not room is Wire:
			s.job.left -= dt
			var d := City.door(s.job.to)
			if Vector2(player.position.x - d.x, player.position.z - d.z).length() < 3.5:
				s.cr += s.job.pay
				st.add_need("energy", -6)
				st.add_need("fun", 6)
				delivered = [s.job.to, s.job.left, "Delivered to %s. +%d¢.%s%s" % [City.place_name(s.job.to), int(s.job.pay), st.train("body", 0.15), venues.delivered()]]
				s.job = {}
			elif s.job.left <= 0:
				s.job = {}
				ui.toast("Too slow. The client cancelled.")
		var fit: bool = s.energy > 0 and s.food > 0
		_check_collapse()
		if delivered and fit:
			scenes.deliver(delivered[0], delivered[1], func():
				if playing:
					ui.toast(delivered[2]))
	if ui.game is Games.Dance:
		player.dance(clock.beat, [ui.game.move])
		player.rotation.y = lerp_angle(player.rotation.y, 0.0, 1.0 - exp(-dt * 6.0))
		yaw = lerp_angle(yaw, 0.45, 1.0 - exp(-dt * 2.5)) # seen from the front
		pitch = lerpf(pitch, 0.12, 1.0 - exp(-dt * 2.5))
	elif player.doing() in Dance.MOVES and not scenes.active:
		player.rest()
	if scenes.other or scenes.stage:
		speed = player.walk_on(dt)
	_fidget(dt, speed != 0.0 or _turning != 0.0 or menu or scenes.other != null or not scenes.stage.is_empty())
	player.animate(dt, speed)
	if player.stepped:
		var surface := "stone" if room or city.on_pavement(player.position) else "road"
		audio.step("wet" if weather.wet() > 0.7 and surface == "road" else surface)

	if menu:
		_vel = Vector3.ZERO
		_turning = 0.0
	near = {}
	var best := 4.0
	var label := ""
	if room:
		_near_inside()
		label = near.get("label", "")
	for c in contacts if room == null else []:
		var d: float = c.node.position.distance_to(player.position)
		if d < best:
			best = d
			near = {"contact": c.data}
			label = "Talk to " + c.data.n
	for c in seekers if room == null else []:
		var d: float = c.node.position.distance_to(player.position)
		if d < best and not Interior.Order.has(st.s, c.data.id):
			best = d
			near = {"seeker": c}
			label = "Talk to " + c.data.n
	if near.is_empty() and room == null:
		best = 2.0
		for id in city.doors:
			var d: float = city.doors[id].pos.distance_to(player.position)
			if d < best:
				best = d
				near = {"door": id}
				label = "Enter " + city.doors[id].sign
				if Business.LIST.has(city.doors[id].room):
					label += "  ·  yours" if st.owns(city.doors[id].room) else "  ·  for sale"
		for v in city.vendors:
			var d: float = v.pos.distance_to(player.position)
			if d < best:
				best = d
				near = {"vendor": v}
				label = "Buy something to eat" if v.kind == "food" else "Buy a drink"
		for k in City.PLACES:
			var d := City.door(k)
			if Vector2(player.position.x - d.x, player.position.z - d.z).length() < 3.5:
				near = {"place": k}
				label = "Enter " + City.PLACES[k].n
		for id in Districts.LIST:
			if Districts.metro(id).distance_to(player.position) < 2.2:
				near = {"metro": id}
				label = "Take the metro"
			elif Districts.LIST[id].has("sight") and Districts.sight(id).distance_to(player.position) < 2.4:
				near = {"sight": id}
				label = venues.sight(id).title
	city.near_ring = near.get("place", "")
	ui.prompt.visible = not near.is_empty() and not menu
	if ui.prompt.visible:
		ui.offer(label)
	beacon.visible = not s.job.is_empty() and room == null
	if beacon.visible:
		beacon.position = City.door(s.job.to) + Vector3(0, 30, 0)
	_hud_t += dt
	if _hud_t > 0.15:
		_hud_t = 0.0
		ui.refresh()
	_save_t += dt
	if _save_t > 5.0:
		_save_t = 0.0
		save()

func _blocked(x: float, z: float) -> bool:
	return room.blocked(Vector3(x, 0, z), 0.55) if room else city.blocked(x, z, 0.7)

## Whether a person in a scene can stand somewhere. Their own space does not count.
func blocked_for(who: Node3D, at: Vector3) -> bool:
	if room:
		return room.blocked(at, 0.55 if who == player else 0.4, room.space_of(who))
	return city.blocked(at.x, at.z, 0.7)

## How far a camera can back away from `look` along `dir`.
func clear_view(look: Vector3, dir: Vector3, want: float) -> float:
	if room:
		return room.clear_distance(look, dir, want)
	var close := city.around(look)
	for b in close.solids + close.overhead:
		var hit = b.intersects_segment(look, look + dir * want)
		if hit != null:
			want = minf(want, maxf(1.5, look.distance_to(hit) - 0.6))
	return want

func _near_inside() -> void:
	var best := 2.1
	for s in room.stations:
		var d: float = s.pos.distance_to(player.position)
		if d < best:
			best = d
			near = {"station": s, "label": s.label}
	if player.position.distance_to(Interior.SPOT + room.way_out) < minf(best, 1.5):
		near = {"exit": true, "label": "Back to the hall" if room_id.ends_with(BACK) else "Leave"}
	var one := room.member_at(player.position)
	if one and (near.is_empty() or one.node.global_position.distance_to(player.position) < best):
		near = {"member": one, "label": "Talk to " + Interior.Order.PEOPLE[one.member].n}

## Smoothed follow camera that shortens its arm when a building is in the way.
func _update_camera(dt: float) -> void:
	_focus = _focus.lerp(player.position, 1.0 - exp(-dt * 12.0))
	var look := _focus + Vector3(0, 2.5, 0)
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	if room: # over the shoulder, so the player does not hide the room
		var side := Vector3(cos(yaw), 0, -sin(yaw))
		look += side * maxf(0.0, room.clear_distance(look, side, 1.5) - 0.6)
	var want := dist
	var end := look + dir * dist
	if room:
		want = room.clear_distance(look, dir, dist if room is Wire else minf(dist, 7.5))
	if ui.game is Games.Dance:
		want = minf(want, 5.2)
	var close := city.around(look)
	for b in close.solids + close.overhead if room == null else []:
		var hit = b.intersects_segment(look, end)
		if hit != null:
			want = minf(want, maxf(2.5, look.distance_to(hit) - 0.8))
	_cam_dist = want if want < _cam_dist else lerpf(_cam_dist, want, 1.0 - exp(-dt * 4.0))
	cam.position = look + dir * _cam_dist
	player.visible = _cam_dist > 1.3 # backed into a corner: look past the player
	cam.look_at(look)
	scenes.shoot(cam, dt)
	if _shake > 0:
		cam.h_offset = randf_range(-1, 1) * _shake * 0.3
		cam.v_offset = randf_range(-1, 1) * _shake * 0.3
		_shake = maxf(0.0, _shake - dt * 1.6)
	else:
		cam.h_offset = 0
		cam.v_offset = 0
