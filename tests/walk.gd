extends SceneTree
## Checks that every venue and contact can be reached on foot, and that old saves still have a place to stand.
## godot --headless --path . --script res://tests/walk.gd
const STEP := 0.25

func _init() -> void:
	var City = load("res://scripts/city.gd")
	var city = City.new()
	city.font = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	root.add_child(city)
	var t0 := Time.get_ticks_msec()
	city.build()
	print("city built in %d ms, %d nodes, %d solids, %d low obstacles" % [Time.get_ticks_msec() - t0, city.get_child_count(), city.solids.size(), city.kit.blockers.size()])
	var seen := {Vector2i(0, int(173 / STEP)): true}
	var todo: Array[Vector2i] = [Vector2i(0, int(173 / STEP))]
	while todo:
		var c: Vector2i = todo.pop_back()
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + o
			if not seen.has(q) and not city.blocked(q.x * STEP, q.y * STEP, 0.7):
				seen[q] = true
				todo.append(q)
	var bad := 0
	var goals := {}
	for k in City.PLACES:
		goals[k] = City.door(k)
	for c in load("res://scripts/venues.gd").NPCS:
		goals[c.id] = Vector3(c.x, 0, c.z)
	for id in city.doors:
		goals["door " + id] = city.doors[id].pos
	for k in goals:
		if not seen.has(Vector2i(roundi(goals[k].x / STEP), roundi(goals[k].z / STEP))):
			bad += 1
			print("CANNOT REACH ", k)
	var D = load("res://scripts/districts.gd")
	for id in D.LIST:
		var far := {"metro " + id: D.metro(id)}
		if D.LIST[id].has("sight"):
			far["sight " + id] = D.sight(id)
		for k in far:
			goals[k] = far[k]
			if not seen.has(Vector2i(roundi(far[k].x / STEP), roundi(far[k].z / STEP))):
				bad += 1
				print("CANNOT REACH ", k, " ", far[k])
	for h in city.hangouts:
		if city.blocked(h.pos.x, h.pos.z, 1.3):
			bad += 1
			print("NO ROOM FOR PEOPLE AT ", h.pos)
	# nothing big stands on a road
	for b in city.solids + city.kit.blockers:
		for f in [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(0.5, 0, 0.5)]:
			var p: Vector3 = b.position + b.size * f
			if absf(p.x) < 184.0 and absf(p.z) < 184.0 and not D.shut(p.x, p.z) and maxf(absf(p.x - roundf(p.x / 40.0) * 40.0), absf(p.z - roundf(p.z / 40.0) * 40.0)) > 15.9:
				bad += 1
				print("ON THE ROAD: ", b)
				break
	# every spot, blocked or not, must resolve to one that connects to the rest of the city
	var stuck := 0
	for x in range(-183, 184):
		for z in range(-183, 184):
			var p: Vector3 = city.free_spot(Vector3(x, 0, z))
			var hit := false
			for dx in [0, 1, -1]:
				for dz in [0, 1, -1]:
					hit = hit or seen.has(Vector2i(roundi(p.x / STEP) + dx, roundi(p.z / STEP) + dz))
			if not hit:
				stuck += 1
				if stuck < 8:
					print("cut off: ", p)
	print("%d goals, %d unreachable, %d of %d spots cut off" % [goals.size(), bad, stuck, 367 * 367])
	print("WALK OK" if bad == 0 and stuck == 0 else "WALK FAILED")
	quit()
