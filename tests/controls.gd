extends "res://tests/tour.gd"
## Real key presses: A and D turn, W and S walk along the way the player faces, and the camera comes round behind.
## godot --headless --fixed-fps 60 --path . res://tests/controls.tscn
## Pictures: godot --windowed --fixed-fps 20 --path . res://tests/controls.tscn -- film=/tmp/x
var bad := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("PROBLEM ", what)

func hold(key: Key, on: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = on
	Input.parse_input_event(e)

func ahead() -> Vector3:
	return Vector3(sin(main.player.rotation.y), 0, cos(main.player.rotation.y))

## How far the camera is from standing right behind, in radians.
func off() -> float:
	return absf(angle_difference(main.yaw, main.player.rotation.y + PI))

## The middle of a place with nothing in the way, so wide.
func _open(wide: float) -> Vector3:
	for ring in range(0, 170, 4):
		for k in 24:
			var at := Vector3(cos(TAU * k / 24) * ring, 0, sin(TAU * k / 24) * ring)
			var free := true
			for x in range(-int(wide), int(wide) + 1):
				for z in range(-int(wide), int(wide) + 1):
					free = free and not main.city.blocked(at.x + x, at.z + z, 0.7)
			if free:
				return at
	check(false, "no open place in the city")
	return Vector3.ZERO

func _run() -> void:
	await wait(2)
	main.new_life()
	var film := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("film="):
			film = a.substr(5)
	main.player.position = _open(9.0)
	main._focus = main.player.position
	main.traffic.visible = film != ""
	await wait(5)
	if film:
		await _film(film)
		return
	for key in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT]:
		var side := 1.0 if key in [KEY_A, KEY_LEFT] else -1.0
		var from: float = main.player.rotation.y
		var at: Vector3 = main.player.position
		hold(key, true)
		await wait(40)
		hold(key, false)
		var turned := angle_difference(from, main.player.rotation.y)
		check(turned * side > 1.2 and turned * side < 2.6, "%s turns %.2f" % [OS.get_keycode_string(key), turned])
		check(off() < 0.6, "the camera lags %.2f behind a turn" % off())
		await wait(60)
		check(main.player.position.distance_to(at) < 0.01, "turning walks away")
		check(off() < 0.03, "the camera stops %.2f short" % off())
	for key in [KEY_W, KEY_S]:
		var at: Vector3 = main.player.position
		var way := ahead()
		var side := 1.0 if key == KEY_W else -1.0
		hold(key, true)
		await wait(30)
		hold(key, false)
		var went: Vector3 = main.player.position - at
		check(went.dot(way) * side > 1.0 and went.cross(way).length() < 0.05, "%s goes %s, facing %s" % [OS.get_keycode_string(key), went, way])
		check(ahead().dot(way) > 0.999, "walking turns the player")
		await wait(20)
	main.player.position = _open(9.0)
	# in a circle: the player runs where they face, the camera is never far behind
	hold(KEY_W, true)
	hold(KEY_A, true)
	for i in 120:
		await wait(1)
		if i > 20:
			check(off() < 0.6 and main._vel.normalized().dot(ahead()) > 0.95, "running in a circle: camera off by %.2f, going %.2f" % [off(), main._vel.normalized().dot(ahead())])
	hold(KEY_A, false)
	hold(KEY_W, false)
	await wait(60)
	# a look around stays, until the next step
	main._drag = true
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(300, 0)
	main._unhandled_input(m)
	main._drag = false
	await wait(60)
	check(off() > 1.4, "the camera does not stay where it was turned")
	hold(KEY_W, true)
	await wait(8)
	check(off() > 1.0, "the camera snaps back")
	await wait(80)
	hold(KEY_W, false)
	check(off() < 0.05, "the camera does not come back")
	print("CONTROLS OK" if bad == 0 else "CONTROLS FAILED")
	get_tree().quit()

func _film(to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	main.weather.apply_quality(0)
	main.ui.toast_panel.visible = false
	var n := 0
	for step in [[[], 10], [[KEY_A], 24], [[], 8], [[KEY_D], 36], [[], 8], [[KEY_W], 24], [[KEY_W, KEY_A], 26], [[KEY_W], 14], [[KEY_W, KEY_D], 40], [[], 12], [[KEY_S], 24], [[], 8]]:
		for k in step[0]:
			hold(k, true)
		for i in step[1]:
			await wait(1)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [to, n], 0.9)
			n += 1
		for k in step[0]:
			hold(k, false)
	OS.kill(OS.get_process_id())
