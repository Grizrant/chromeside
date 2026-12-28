extends SceneTree
## Builds the room behind every door and checks that each spot in it, and the way out, can be walked to.
## godot --headless --path . --script res://tests/rooms.gd
const STEP := 0.2

func _init() -> void:
	var City = load("res://scripts/city.gd")
	var Interior = load("res://scripts/interior.gd")
	var Venues = load("res://scripts/venues.gd")
	var city = City.new()
	city.font = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	root.add_child(city)
	city.build()
	var jobs := []
	for k in City.PLACES:
		jobs.append([k, k, Color(City.PLACES[k].c), hash(k), true, true])
		jobs.append([k, k, Color(City.PLACES[k].c), hash(k), false, false])
	var kinds := {}
	for id in city.doors:
		var d: Dictionary = city.doors[id]
		jobs.append([id, d.room, d.color, d.seed, true, false])
		kinds[d.room] = kinds.get(d.room, 0) + 1
		if d.room == "order": # and what lies behind it
			jobs.append([id + "/back", "cloister", d.color, d.seed, true, false])
			kinds["cloister"] = 1
	print("doors: ", city.doors.size(), " ", kinds)
	var bad := 0
	for k in Interior.PLANS:
		if not City.PLACES.has(k) and not kinds.has(k):
			bad += 1
			print("NO DOOR LEADS TO ", k)
	var slowest := 0
	var Kit = load("res://scripts/city_kit.gd")
	for j in jobs:
		var t0 := Time.get_ticks_msec()
		Kit.noted = []
		var room = Interior.new()
		root.add_child(room)
		room.build(j[1], j[2], j[3], city.font, city, j[4], j[5])
		slowest = maxi(slowest, Time.get_ticks_msec() - t0)
		bad += _check(room, "%s (%s)" % [j[0], j[1]], Interior.SPOT)
		bad += _flicker(Kit.noted, "%s (%s)" % [j[0], j[1]])
		root.remove_child(room)
		room.free()
	print("%d rooms, slowest %d ms to build, %d problems" % [jobs.size(), slowest, bad])
	print("ROOMS OK" if bad == 0 else "ROOMS FAILED")
	quit()

## Two boxes of different stuff whose tops lie at the same height flicker where they overlap, unless something covers them.
func _flicker(boxes: Array, who: String) -> int:
	var bad := 0
	var flat := boxes.filter(func(b): return b[2] and b[0].size.x > 0.3 and b[0].size.z > 0.3)
	for i in flat.size():
		for k in i:
			var a: AABB = flat[i][0]
			var b: AABB = flat[k][0]
			if absf(a.end.y - b.end.y) > 0.003 or flat[i][1] is Dictionary and flat[k][1] is Dictionary and flat[i][1] == flat[k][1]:
				continue
			var both := a.intersection(b)
			if both.size.x < 0.1 or both.size.z < 0.1:
				continue
			var at := Vector3(both.get_center().x, both.end.y + 0.006, both.get_center().z)
			if boxes.any(func(c): return c[0].has_point(at)):
				continue
			bad += 1
			print(who, ": two surfaces at the same height ", snapped(both.end.y, 0.001), " around ", at.snapped(Vector3.ONE * 0.1), ", ", both.size.snapped(Vector3.ONE * 0.1))
	return bad

func _check(room, who: String, spot: Vector3) -> int:
	var bad := 0
	var start := Vector2i(0, roundi(room.spawn.z / STEP))
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	if room.blocked(spot + room.spawn, 0.55):
		print(who, ": something stands where the player comes in")
		return 1
	while todo:
		var c: Vector2i = todo.pop_back()
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + o
			if not seen.has(q) and not room.blocked(spot + Vector3(q.x, 0, q.y) * STEP, 0.55):
				seen[q] = true
				todo.append(q)
	if room.stations.is_empty():
		bad += 1
		print(who, ": nothing to do")
	var goals: Array = room.stations.map(func(s): return [s.label, s.pos - spot, 1.0])
	goals.append(["way out", room.way_out, 1.2])
	for g in goals:
		var best := INF
		for q in seen:
			best = minf(best, Vector2(q.x * STEP - g[1].x, q.y * STEP - g[1].z).length())
		if best > g[2]:
			bad += 1
			print(who, ": cannot reach ", g[0], ", closest ", snappedf(best, 0.1))
	for i in room.stations.size():
		for k in i:
			if room.stations[i].pos.distance_to(room.stations[k].pos) < 1.5:
				bad += 1
				print(who, ": two spots on top of each other")
	for b in room.solids:
		if absf(b.get_center().x) > room.size.x * 0.5 or absf(b.get_center().z) > room.size.z * 0.5:
			bad += 1
			print(who, ": furniture outside the walls ", b)
	return bad
