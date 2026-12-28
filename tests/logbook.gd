extends Node
## The log of a session: what is in it, what must never be in it, and what the next session says about one that was not closed.
## godot --headless --path . --fixed-fps 30 res://tests/logbook.tscn
const Logbook = preload("res://scripts/logbook.gd")
const NAME := "Quizzaciously"
var bad := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("PROBLEM: ", what)

func text(book) -> String:
	return FileAccess.get_file_as_string(book.path)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	for f in Logbook.sessions():
		DirAccess.remove_absolute(Logbook.DIR.path_join(f))
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.State.save_path = "user://log_test.json"
	await frames(5)
	main.st.fresh(NAME, "street", "Cyan", "female")
	main._begin()
	await frames(5)
	await main.go_through("ripper")
	await frames(5)
	main.ui.open_sheet(main.venues.goals)
	main.ui.open_sheet(main.venues.menu.bind("ripper"))
	main.set_quality(1)
	main.ui.open_settings()
	main.ui.close_sheet()
	await main.go_through("")
	await frames(5)
	var home := OS.get_environment("HOME")
	push_error("cannot read %s/secret.txt" % home)
	push_warning("nor C:\\Users\\Somebody\\file or /home/somebody/file")
	for i in 25:
		push_error("the same")
	await frames(2)
	OS.delay_msec(Logbook.STUCK + 900)
	await frames(8)
	OS.delay_msec(400)
	await frames(2)
	main.book.status()
	var log_ := text(main.book)
	for what in ["Chromeside build " + ProjectSettings.get_setting("application/config/version"), "System: ", "Graphics: ", "Display: ", "Graphics driver: ", "Save: none", "Playing: day 1, 08:00, ", "Now in: street, ", "Now in: ripper (ripper)", "Menu: ", "Menu: Settings",
			"Graphics: Medium", "Error: cannot read ~/secret.txt", "Warning: nor ~\\file or ~/file", "10 times now", "The game has not moved for 5 s", "The game moves again, after ", "Status: ", "MB", "saved "]:
		check(log_.contains(what), "missing: " + what)
	check(log_.count("Error: the same") == 4, "the same error is there %d times" % log_.count("Error: the same"))
	for what in [NAME, home, "Somebody", "somebody"]:
		check(not log_.contains(what), "it holds " + what)
	# a save that cannot be written
	main.State.save_path = "user://no_such_folder/life.json"
	main.save()
	main.save()
	main.State.save_path = "user://log_test.json"
	main.save()
	log_ = text(main.book)
	check(log_.count("could not be saved") == 1 and log_.contains("Saving works again"), "a failed save is not told once")
	# a second session while the first is open, or has crashed
	var next := Logbook.new()
	next.open()
	log_ = text(next)
	check(log_.contains("was never closed") and log_.contains("    | ") and log_.contains("Saving works again"), "the next session does not tell how the last one ended")
	next.close("test")
	next.close("twice")
	check(text(next).count(Logbook.CLOSED) == 1, "closed once")
	var third := Logbook.new()
	third.open()
	check(not text(third).contains("was never closed"), "a closed session counts as a crash")
	check(third.path != next.path, "two sessions share a file")
	third._size = Logbook.LIMIT - 10
	for i in 5:
		third.note("more")
	third.close("test")
	check(text(third).count("more") == 1 and text(third).contains("is full") and text(third).contains(Logbook.CLOSED), "a full log")
	print(text(main.book))
	for i in 15:
		var b := Logbook.new()
		b.open()
		b.close("test")
	check(Logbook.sessions().size() == Logbook.KEEP, "%d sessions are kept" % Logbook.sessions().size())
	main.queue_free()
	await frames(3)
	print("LOGBOOK FAILED" if bad else "LOGBOOK OK")
	get_tree().quit(1 if bad else 0)
