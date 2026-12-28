extends SceneTree
## Saving: round trip, a damaged file, and a save from build 4 or older.
## godot --headless --path . --script res://tests/saves.gd
func _init() -> void:
	var State = load("res://scripts/state.gd")
	State.save_path = "user://save_test.json"
	var path: String = State.save_path
	for end in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + end):
			DirAccess.remove_absolute(path + end)
	var ok: bool = State.load_save().is_empty()
	var st = State.new()
	st.fresh("Test", "street", "Cyan", "male")
	st.save()
	st.s.cr = 555
	st.save()
	ok = ok and State.load_save().cr == 555 and not FileAccess.file_exists(path + ".tmp")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{\"v\":1,\"na")
	f.close()
	ok = ok and State.load_save().get("name") == "Test"
	# saving over a damaged file must not replace the good copy with it
	st.save()
	ok = ok and State.load_save().cr == 555 and JSON.parse_string(FileAccess.get_file_as_string(path + ".bak")) is Dictionary
	# older saves have neither `look`, `fit` nor `fx`
	var old: Dictionary = State.load_save()
	ok = ok and State.model(old) == "player/male|techwear|techwear|short|1d5c70"
	old.erase("look")
	old.erase("fit")
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	ok = ok and State.load_save().get("name") == "Test" and State.load_save().get("fx", true)
	ok = ok and State.model(State.load_save()) == "player/female|techwear|techwear|bob|1d5c70"
	# a save from builds 10 and 11 has a whole outfit, and each part can be changed from there
	old.fit = "suit"
	ok = ok and State.model(old) == "player/female|suit|suit|bob|1d5c70"
	old = State.dressed(old, "low:mini")
	ok = ok and State.model(old) == "player/female|suit|mini|bob|1d5c70" and State.low_colour(old) == Color(State.LOWS.mini[2])
	old = State.dressed(State.dressed(old, "lc:Moss"), "top:lace")
	ok = ok and State.model(old) == "player/female|lace|mini|bob|1d5c70" and State.low_colour(old) == Color(State.JACKETS.Moss)
	old.top = "gone"
	old.low = "gone"
	ok = ok and State.model(State.dressed(old, "fit:night")) == "player/female|shoulder|tiered|bob|1d5c70" and State.model(old) == "player/female|suit|suit|bob|1d5c70"
	# hair stays through a change of clothes and a shower, and what no longer exists gives way to the usual
	old = State.dressed(State.dressed(State.dressed(old, "hair:bun"), "hc:Copper"), "fit:suit")
	ok = ok and State.model(old) == "player/female|suit|suit|bun|b4552a" and State.bathing(old) == "player/female|swim|swim|bun|b4552a"
	old.hair = "gone"
	old.hc = "gone"
	ok = ok and State.model(old) == "player/female|suit|suit|bob|1d5c70"
	print("SAVES OK" if ok else "SAVES FAILED")
	quit(0 if ok else 1)
