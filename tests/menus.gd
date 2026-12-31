extends "res://tests/tour.gd"
## The title screen and the menus with a real mouse, keyboard and gamepad: headless, `res://tests/menus.tscn`.
var ok := true

func check(yes: bool, words: String) -> void:
	if not yes:
		ok = false
		print("PROBLEM ", words)

func click(c: Control) -> void:
	await wait(4) # the layout settles first
	var at := c.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = root_to_screen(at)
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)
		await wait(2)

func root_to_screen(p: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * p

func send(e: InputEvent) -> void:
	for down in [true, false]:
		var one := e.duplicate()
		one.pressed = down
		Input.parse_input_event(one)
		await wait(2)

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	await send(e)

func pad(button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	await send(e)

func named(words: String, under: Node) -> Button:
	for b in under.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text.begins_with(words) or b.find_children("*", "Label", true, false).any(func(l): return l.text == words)):
			return b
	check(false, "no button " + words)
	return null

func _run() -> void:
	var ui = main.ui
	await wait(5)
	ui.show_title({})
	check(not ui.cont_button.visible, "Continue without a life")
	await click(named("New life", ui.title_screen))
	check(ui._maker.visible and not ui._front.visible and not main.playing, "New life does not open its page")
	await click(named("Hacker", ui.title_screen))
	check(ui.choice.bg == "tinker" and "Tech 4" in ui.bg_desc.text, "the background is not picked")
	await key(KEY_ESCAPE)
	check(ui._front.visible, "Esc does not lead back")
	await click(named("New life", ui.title_screen))
	await click(named("Start this life", ui.title_screen))
	check(main.playing and int(main.st.s.sk.tech) == 4, "no life begins")
	await wait(5)

	# mouse: a switch, one of several, and the buttons under the map
	await click(named("Settings & controls", ui.hud))
	check(ui.sheet_open(), "the display does not open the settings")
	var was: bool = main.st.games_on()
	await wait(4)
	await click(named("Minigames", ui.sheet))
	check(main.st.games_on() != was and ui.sheet_open(), "the switch does not switch")
	await wait(4)
	await click(named("Male", ui.sheet))
	check(main.st.s.look == "male" and ui.sheet_open(), "the character does not change")
	await wait(4)
	await click(named("Medium", ui.sheet))
	check(main.weather.quality == 1, "the graphics do not change")
	await wait(4)
	await click(named("Save and return to title", ui.sheet))
	check(ui.title_screen.visible and ui.cont_button.visible and not main.playing, "no way back to the title")
	check("replaces" in ui._over.text, "no warning before a life is replaced")
	await click(named("Low", ui.title_screen))
	await click(ui.cont_button)
	check(main.playing and main.weather.quality == 0, "the graphics picked on the title screen are forgotten")
	await wait(5)

	# keyboard and gamepad
	main.st.s.cr = 500
	main.st.s.food = 40.0
	ui.open_sheet(main.venues.menu.bind("noodle"))
	await wait(3)
	await key(KEY_ENTER)
	check(main.st.s.cr == 500, "Enter buys before anything is chosen")
	await key(KEY_DOWN)
	var held = get_viewport().gui_get_focus_owner()
	check(held is Button and held.text.begins_with("Synth"), "Down does not choose the first entry")
	await key(KEY_ENTER)
	await wait(3)
	check(main.st.s.cr < 500, "Enter does not take the choice")
	held = get_viewport().gui_get_focus_owner()
	check(held is Button and held.text.begins_with("Synth"), "the choice is lost after buying")
	await pad(JOY_BUTTON_DPAD_DOWN)
	held = get_viewport().gui_get_focus_owner()
	check(held is Button and held.text.begins_with("Deluxe"), "the gamepad does not move the choice")
	check(ui._leave_key.label.text == "B", "the gamepad is not told its own button")
	var cr: int = main.st.s.cr
	await pad(JOY_BUTTON_A)
	await wait(3)
	check(main.st.s.cr < cr, "A does not take the choice")
	await pad(JOY_BUTTON_B)
	check(not ui.sheet_open(), "B does not close the menu")
	check(get_viewport().gui_get_focus_owner() == null, "something keeps the keys after the menu is gone")

	# every menu fits on low and wide screens, and nothing sticks out at the side
	for size_ in [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(2560, 1080), Vector2i(1280, 1024)]:
		get_window().size = size_
		await wait(3)
		for m in [main.venues.goals, ui._settings, main.venues.wardrobe, main.venues.rail.bind("hair"), main.venues.metro.bind("C"), main.venues.holdings, main.venues.contact.bind(main.Venues.NPCS[0])]:
			ui.open_sheet(m)
			await wait(8)
			var r: Rect2 = ui.sheet.get_global_rect()
			check(ui._foot.get_global_rect().end.y < ui.root.size.y, "%s hides its way out at %s" % [ui._title, size_])
			check(Rect2(Vector2.ZERO, ui.root.size).encloses(r), "%s sticks out at %s: %s" % [ui._title, size_, r])
			check(r.size.y == ui.root.size.y, "%s does not fill the height at %s" % [ui._title, size_])
			ui.close_sheet()
		ui.open_map()
		await wait(8)
		check(Rect2(Vector2.ZERO, ui.root.size).encloses(ui.sheet.get_global_rect()), "the map sticks out at %s: %s" % [size_, ui.sheet.get_global_rect()])
		ui.close_sheet()
	get_window().size = Vector2i(1600, 900)
	await wait(3)
	main.st.s.mini = true
	main.start_game("sequence")
	await wait(8)
	var mid: Rect2 = ui.sheet.get_global_rect()
	check(mid.size.y < 600 and absf(mid.get_center().x - ui.root.size.x * 0.5) < 2, "the instructions are not in the middle: %s" % mid)
	ui.close_sheet()
	# the three pages lead to each other
	ui.open_map()
	await wait(3)
	await click(named("Settings", ui.sheet))
	await wait(3)
	check(ui._title == "Settings", "the bar at the top does not lead to the settings")
	await click(named("Goals", ui.sheet))
	await wait(3)
	check(ui._title == "The life", "the bar at the top does not lead to the goals")
	ui.close_sheet()
	print("MENUS OK" if ok else "MENUS FAILED")
	get_tree().quit()
