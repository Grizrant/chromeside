extends "res://tests/tour.gd"
## Pictures of the title screen, the display and the menus: `res://tests/screens.tscn -- out=/tmp/x back=/tmp/x/back.png name,name`.
## The city is drawn once and kept in `back`; after that only the interface is drawn, which takes seconds instead of minutes.
var back := "/tmp/shots/back.png"
var pick := []

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
			DirAccess.make_dir_recursive_absolute(out)
		elif a.begins_with("back="):
			back = a.substr(5)
		else:
			pick = a.split(",")
	if not FileAccess.file_exists(back):
		main.ui.root.visible = false
		await wait(12)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(back.replace(".png", "-title.png"))
		main.new_life()
		main.st.s.min = 22 * 60.0
		at(9, 24, 0.55, 0.3, 13)
		await wait(30)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(back)
		print("BACK OK")
		get_tree().quit()
		return
	get_viewport().disable_3d = true
	var under := CanvasLayer.new()
	under.layer = -1
	var pic := TextureRect.new()
	pic.texture = ImageTexture.create_from_image(Image.load_from_file(back.replace(".png", "-title.png")))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	under.add_child(pic)
	add_child(under)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await wait(5)
	main.ui.show_title({})
	await wait(5)
	await snap("title-first")
	main.ui.show_title({"name": "Neela", "day": 41, "look": "female", "hair": "bun", "hc": "Copper", "top": "coat", "low": "slim", "jk": "Violet"})
	await wait(60)
	await snap("title")
	main.ui.make_life(true)
	await wait(60)
	await snap("new-life")
	main.new_life()
	pic.texture = ImageTexture.create_from_image(Image.load_from_file(back))
	var ui = main.ui
	var s: Dictionary = main.st.s
	s.min = 22 * 60.0 + 14
	at(9, 24, 0.55, 0.3, 13)
	await wait(10)
	await snap("toast")
	ui.toast_panel.visible = false
	s.merge({"cr": 18450, "food": 82.0, "energy": 21.0, "clean": 64.0, "fun": 47.0, "social": 12.0, "day": 41, "debt": 240}, true)
	s.sk.merge({"tech": 7, "body": 4, "charm": 5}, true)
	s.job = {"to": "gym", "left": 74.0, "pay": 210}
	ui.banner("Lantern Quarter", Color("ff8a3a"))
	ui.refresh()
	await wait(80)
	main.set_process(false) # which would take the prompt away again
	ui.offer("Enter NOODLES 24/7")
	ui.prompt.visible = true
	ui._banner.modulate.a = 1.0
	await wait(2)
	await snap("hud")
	ui.scene_mode(true)
	ui.say("Jinx", "Real pork? In this economy? Sit down.")
	await wait(2)
	await snap("speech")
	ui.say("", "")
	ui.scene_mode(false)
	ui._banner.modulate.a = 0.0
	main.set_process(true)
	ui.banner("", Color.WHITE)
	var menus := {"map": ui.open_map, "goals": main.open_goals, "settings": ui.open_settings,
		"noodle": ui.open_sheet.bind(main.venues.menu.bind("noodle")), "corp": ui.open_sheet.bind(main.venues.menu.bind("corp")),
		"ripper": ui.open_sheet.bind(main.venues.menu.bind("ripper")), "contact": ui.open_sheet.bind(main.venues.contact.bind(main.Venues.NPCS[0])),
		"rail": ui.open_sheet.bind(main.venues.rail.bind("hc")), "wire": ui.open_sheet.bind(main.venues.chromewire), "wardrobe": ui.open_sheet.bind(main.venues.wardrobe), "metro": ui.open_sheet.bind(main.venues.metro.bind("C")), "books": ui.open_sheet.bind(main.venues.holdings)}
	for n in menus:
		menus[n].call()
		await wait(12)
		print("  %s: list %d, panel %d" % [n, ui.sheet_scroll.custom_minimum_size.y, ui.sheet.size.y])
		if n == "noodle":
			ui.note = "You feel a little better. Food +35."
			ui._draw_sheet()
			await wait(4)
		await snap(n)
		ui.sheet_scroll.scroll_vertical = 100000
		if ui.sheet_scroll.scroll_vertical > 0:
			await wait(4)
			await snap(n + "-end")
		ui.close_sheet()
	main.start_game("sequence")
	await wait(8)
	await snap("instructions")
	ui.begin_game()
	await wait(8)
	await snap("game")
	ui.close_sheet()
	if pick.is_empty() or "chromewire" in pick:
		main.st.s.energy = 90.0
		main.enter_room("den")
		main.dive(0)
		await wait(20)
		await snap("chromewire")
		ui.close_sheet()
		await wait(20)
		await snap("chromewire-in")
	print("SCREENS OK")
	get_tree().quit()

func snap(n: String) -> void:
	if pick.is_empty() or n in pick:
		await shot(n)
