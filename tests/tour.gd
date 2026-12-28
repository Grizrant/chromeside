extends Node
## Drives the game for screenshots and a smoke test of every menu and minigame.
var main
var out := "/tmp/shots"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	# never touch the real save
	load("res://scripts/state.gd").save_path = "user://tour_save.json"
	main = load("res://main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()

func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)

func at(x: float, z: float, yaw: float, pitch: float, d: float) -> void:
	main.player.position = Vector3(x, 0, z)
	main._focus = main.player.position
	main.yaw = yaw
	main.pitch = pitch
	main.dist = d

func _run() -> void:
	if "games" in OS.get_cmdline_user_args():
		get_viewport().disable_3d = true
		main.new_life()
		await _actions()
		return
	await wait(30)
	await shot("title")
	main.new_life()
	main.st.s.min = 22 * 60.0
	main.ui.toast_panel.visible = false
	at(0, 173, 0, 0.24, 12)
	await wait(30)
	await shot("home")
	at(9, 24, 0.55, 0.3, 13)
	await wait(30)
	await shot("plaza")
	at(33, 19, -0.9, 0.16, 9)
	await wait(30)
	await shot("street")
	if "quick" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	main.st.s.min = 11 * 60.0
	at(0, 24, 0.3, 0.4, 16)
	await wait(30)
	await shot("day")
	await _actions()

func _actions() -> void:
	# every menu action and every minigame
	main.st.s.min = 9 * 60.0
	for k in main.City.PLACES:
		main.ui.open_sheet(main.venues.menu.bind(k))
		await wait(1)
	main.open_goals()
	main.ui.open_settings()
	for c in main.Venues.NPCS:
		main.ui.open_sheet(main.venues.contact.bind(c))
		await wait(1)
		main.venues._chat(c, c.lines[0])
		main.venues._gift(c)
	main.st.s.cr = 9000
	for w in main.State.WARE:
		main.venues._install(w, w.c)
	main.venues._take_job()
	for id in ["sequence", "circuit", "cipher", "ice", "lift", "dance", "cook", "sort", "sermon"]:
		if id == "sermon":
			main.venues._take_ladle()
		main.st.s.energy = 90.0
		main.st.s.food = 90.0
		main.start_game(id)
		await wait(1)
		await shot("how_" + id)
		main.ui.begin_game()
		await wait(8)
		await shot("game_" + id)
		var g = main.ui.game
		for k in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_SPACE, KEY_LEFT]:
			g.key(k)
		if id == "cipher":
			for i in 7:
				g.guess = [6, 5, 4, 3]
				if not g.over:
					g.check()
		if id == "sort":
			for i in 12:
				if not g.over:
					g.file(2)
		if id == "sequence":
			g.ready_for_input = true
			while not g.over:
				g.press(g.seq[g.at])
		if id == "circuit" or id == "ice" or id == "cook":
			g.left = 0.001
			await wait(3)
		if id == "lift":
			for i in 5:
				g.lift()
				g._process(0.6)
				g.lift()
		if id == "sermon":
			g.voice.time = 99.0
			await wait(3)
		if id == "dance":
			g.floor_view.time = 99.0
			await wait(3)
		print("game ", id, " over=", g.over if is_instance_valid(g) else true, " cr=", main.st.s.cr)
		main.ui.close_sheet()
		await wait(2)
	main.st.s.energy = 0.0
	main.after_action()
	main.save()
	print("loaded ", main.State.load_save().get("name", "?"))
	main.to_title()
	await wait(3)
	print("TOUR OK")
	get_tree().quit()
