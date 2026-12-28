extends SceneTree
## Every dance on several bodies: no jumps, also where it repeats, feet that stand do not slide, and none goes through the floor.
## godot --headless --path . --script res://tests/dance.gd
const Person = preload("res://scripts/character.gd")
const Dance = preload("res://scripts/dance.gd")
const WHO := ["player/female|tank|techwear", "player/male|techwear|techwear", "revue_a", "revue_c", "crowd_b"]
const STEPS := 32 # for each beat

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var bad := 0
	for who in WHO:
		var p = Person.new()
		root.add_child(p)
		p.setup(who, Color.WHITE, Color.WHITE)
		var sk: Skeleton3D = p._skeleton
		var size: float = sk.global_basis.get_scale().x
		for move in Dance.MOVES:
			p.act(move, 1.0, 0.0)
			p.animate(0.001, 0.0)
			var a: Animation = p._anim.get_animation(move)
			if not is_equal_approx(a.length, Dance.MOVES[move] / Dance.TEMPO):
				print("PROBLEM %s lasts %.2f s" % [move, a.length])
				bad += 1
			var was := {}
			var worst := {"slide": 0.0, "low": 0.0, "jump": 0.0}
			for k in Dance.MOVES[move] * STEPS + 1:
				p._anim.seek(fposmod(float(k) / STEPS / Dance.TEMPO, a.length), true)
				for bone in ["LeftToeBase", "RightToeBase", "LeftHand", "RightHand", "Head"]:
					var i := sk.find_bone(bone)
					var at: Vector3 = sk.get_bone_global_pose(i).origin * size
					var up: float = at.y - sk.get_bone_global_rest(i).origin.y * size
					if was.has(bone):
						var went: float = at.distance_to(was[bone][0])
						worst.jump = maxf(worst.jump, went)
						if bone.ends_with("ToeBase") and maxf(up, was[bone][1]) < 0.004 and move != "Twist": # the twist turns on its feet
							worst.slide = maxf(worst.slide, went)
					if bone.ends_with("ToeBase"):
						worst.low = minf(worst.low, up)
					was[bone] = [at, up]
			# in metres for each 32nd of a beat
			if worst.slide > 0.012 or worst.low < -0.02 or worst.jump > 0.2:
				bad += 1
				print("PROBLEM %s, %s: %s" % [who, move, worst])
		p.free()
	print("DANCE OK" if bad == 0 else "DANCE FAIL, %d problems" % bad)
	quit(1 if bad else 0)
