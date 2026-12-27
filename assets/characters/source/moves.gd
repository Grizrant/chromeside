extends SceneTree
## Puts the clips of two exported people into the two libraries in `moves/`, which everyone shares.
## Export `player_female.json` and `player_male.json` with the clips listed in ../README.md, then:
## godot --headless --path . --script res://assets/characters/source/moves.gd -- FOLDER_WITH_THE_TWO_GLBS
## A second word names the libraries: `-- FOLDER show` writes show_a and show_b, the steps of the stage show.
func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	var name_: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "moves"
	for pair in [["player_female", "a"], ["player_male", "b"]]:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file("%s/%s.glb" % [from, pair[0]], state) != OK:
			quit(1)
			return
		var body := doc.generate_scene(state)
		var anim: AnimationPlayer = body.find_child("AnimationPlayer", true, false)
		var library := AnimationLibrary.new()
		for clip in anim.get_animation_list():
			if clip in ["Idle", "Talk with gestures", "Walk", "Run"]:
				continue # these are in the GLBs already
			var a: Animation = anim.get_animation(clip).duplicate(true)
			a.optimize(0.002, 0.004, 4)
			library.add_animation(clip, a)
		ResourceSaver.save(library, "res://assets/characters/moves/%s_%s.res" % [name_, pair[1]], ResourceSaver.FLAG_COMPRESS)
		body.free()
	quit()
