extends "res://tests/tour.gd"
## City views only: `res://tests/views.tscn -- name,name` picks some, no names shoots them all.
const VIEWS := {
	# name: [x, z, yaw, pitch, distance, hour]
	"avenue": [20, 34, 0.0, 0.1, 11, 22],
	"noodle": [-87, -101, -0.9, 0.16, 9, 22],
	"home": [0, 173, 0.0, 0.12, 12, 22],
	"homeday": [8, 176, 0.6, 0.25, 15, 13],
	"corp": [-46, -101, -0.25, 0.02, 13, 22],
	"club": [-128, 60, -0.4, 0.08, 12, 22],
	"den": [-72, 140, 0.4, 0.08, 12, 22],
	"courier": [88, 141, 0.4, 0.08, 12, 22],
	"gym": [112, 100, -0.4, 0.08, 12, 22],
	"loft": [128, -20, 0.4, 0.04, 14, 22],
	"plaza": [9, 24, 0.55, 0.3, 13, 22],
	"alley": [-40, 80, 0.0, 0.12, 8, 22],
	"corner": [57, 57, 0.7, 0.14, 10, 22],
	"wall": [66, -28, -1.2, 0.1, 9, 22],
	"high": [-20, 40, 0.0, 0.55, 22, 22],
	"up": [-20, -30, 0.2, 0.06, 7, 22],
	"day": [20, 58, 0.0, 0.16, 12, 11],
	"dayavenue": [-20, 34, 0.0, 0.1, 11, 14],
	"dusk": [60, 34, 0.0, 0.12, 12, 18.6],
	"tower": [0, -28, 0.0, 0.08, 12, 22],
	"red": [-140, 40, 0.0, 0.1, 11, 22],
	"heart": [-120, 14, 0.0, 0.12, 12, 22],
	"slums": [-124, 105, -2.5, 0.14, 11, 22],
	"shacks": [-117, 131, 0.3, 0.3, 14, 22],
	"court": [-160, 136, 0.0, 0.2, 13, 21],
	"ruin": [-160, 178, 0.2, 0.05, 14, 18.6],
	"lantern": [-100, -92, 0.0, 0.1, 12, 22],
	"statue": [-160, -66, 0.0, 0.1, 13, 22],
	"market": [-122, -106, 0.5, 0.2, 12, 22],
	"helix": [20, -88, 0.0, 0.08, 12, 22],
	"garden": [0, -106, 0.0, 0.1, 13, 22],
	"dome": [120, -62, 0.0, 0.1, 14, 22],
	"glass": [146, -104, -0.7, 0.35, 15, 22],
	"furnace": [117, 54, 0.12, 0.06, 13, 22],
	"tanks": [140, 20, -0.8, 0.12, 13, 21],
	"docks": [20, 92, 3.14, 0.1, 12, 22],
	"quay": [60, 180, 2.4, 0.12, 13, 22],
	"yard": [40, 134, 0.3, 0.3, 14, 22],
	"over": [-100, 60, 0.7, 0.9, 26, 22],
	"slumday": [-117, 131, 0.3, 0.3, 14, 13],
	"pier": [60, 172, 2.7, 0.14, 13, 22],
	"gate-k": [-20, 90, 3.14, 0.06, 12, 22],
	"yard-w": [20, 146, -0.55, 0.12, 13, 13],
	"arch": [-140, 34, 0.0, 0.1, 12, 22],
	"gate-c": [20, 119, 0.0, 0.06, 12, 22],
	"gate-k2": [-60, 90, 3.14, 0.06, 12, 22],
	"order": [-141, -72.5, -1.57, 0.08, 11, 22],
	"velvet": [-112.5, 12, 0.0, 0.08, 12, 22],
	"yard-r": [-120, 33, 0.0, 0.2, 12, 22],
	"shut-c": [20, 20, 0.6, 0.12, 12, 22],
	"shut-day": [100, 60, 0.9, 0.25, 14, 13],
	"shut-k": [-160, 118, 0.0, 0.2, 12, 20],
	"vend": [122, 88.5, -0.5, 0.06, 7, 22],
	"vend-day": [-175, 18, -0.5, 0.06, 7, 13],
	"above": [0, 10, 0.3, 1.2, 60, 13],
	# the streets of each district from eye height and from above a crossing, by day so that shapes show
	"st-c": [24.5, 30.0, 0.35, 0.16, 8, 12],
	"st-r": [-95.5, 30.0, 0.35, 0.16, 8, 12],
	"st-l": [-95.5, -50.0, 0.35, 0.16, 8, 12],
	"st-h": [24.5, -128.0, 0.35, 0.16, 8, 12],
	"st-g": [104.5, -90.0, 0.35, 0.16, 8, 12],
	"st-s": [144.5, 70.0, 0.35, 0.16, 8, 12],
	"st-q": [24.5, 150.0, 0.35, 0.16, 8, 12],
	"st-k": [-95.5, 150.0, 0.35, 0.16, 8, 12],
	"st-cross": [24.0, 27.0, 0.7, 0.6, 15, 12],
	"st-front": [6.0, 56.5, 0.5, 0.1, 6, 12],
	"st-night": [24.5, 30.0, 0.35, 0.16, 8, 22],
	"st-alley": [40.0, 50.0, 0.0, 0.16, 8, 12],
	"near-barrier": [-6.0, 17.5, 0.0, 0.2, 3.5, 12],
	"near-stall": [-92.6, -108.5, 0.0, 0.2, 5, 12],
	"near-lamp": [28.6, 27.0, 0.8, 0.14, 5, 12],
	"near-bench": [80.0, -96.0, 0.0, 0.25, 5, 12],
	"near-bin": [-69.0, -122.0, 0.0, 0.2, 5, 12],
	"smelter": [100, 20, -1.2, 0.1, 13, 22],
}

func _run() -> void:
	var quality := -1
	var pick: Array = VIEWS.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
			DirAccess.make_dir_recursive_absolute(out)
		elif a.begins_with("q="):
			quality = int(a.substr(2))
		elif a == "mine": # the loft as its owner sees it
			pass
		else:
			pick = a.split(",")
	await wait(4)
	main.new_life()
	if quality >= 0:
		main.set_quality(quality)
	main.ui.toast_panel.visible = false
	for n in pick:
		if n.begins_with("in-"): # in-store: the first building with a store; in-home: that venue
			await _inside(n.substr(3))
			await wait(14)
			await shot(n)
			print("  t=%d s, %d draws" % [Time.get_ticks_msec() / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			continue
		if main.room:
			main.leave_room()
		if n.begins_with("of-"): # of-temple: a building of that shape, from across the street by day
			for id in main.city.doors:
				var d: Dictionary = main.city.doors[id]
				if d.shape != n.substr(3):
					continue
				main.st.s.min = 13 * 60.0
				at(d.pos.x, d.pos.z, atan2(d.out.x, d.out.z), 0.1, 9)
				await wait(2)
				main.set_process(false)
				var side: Vector3 = d.out.cross(Vector3.UP)
				main.cam.position = d.pos + d.out * 12.5 + side * 2.0 + Vector3(0, 7, 0)
				main.cam.look_at(d.pos + Vector3(0, 9.5, 0))
				await wait(8)
				await shot(n)
				main.set_process(true)
				break
			continue
		if n.begins_with("front-"): # front-radio, front-radio-day: a business to own, from across the street
			var key: String = n.get_slice("-", 1)
			var d: Dictionary = main.city.doors[main.Business.LIST[key].door]
			main.st.s.min = (13 if n.ends_with("-day") else 22) * 60.0
			at(d.pos.x + d.out.x * 2.0, d.pos.z + d.out.z * 2.0, atan2(d.out.x, d.out.z), 0.1, 9)
			await wait(6)
			main.set_process(false)
			var from: Array = {"radio": [9.5, 0.0], "water": [8.0, 1.0], "dream": [13.0, 3.5], "hive": [9.0, -1.0]}.get(key, [13.0, -3.5]) # clear of trees and stalls
			main.cam.position = d.pos + d.out * from[0] + d.out.cross(Vector3.UP) * from[1] + Vector3(0, 3.4, 0)
			main.cam.look_at(d.pos + Vector3(0, 5.6, 0))
			await wait(8)
			await shot(n)
			main.set_process(true)
			continue
		if n in ["map", "metro", "goals", "books"]: # the menus
			at(-131, 10.4, 0.0, 0.2, 10)
			await wait(3)
			if n == "map":
				main.ui.open_map()
			elif n == "goals":
				main.ui.open_sheet(main.venues.goals)
			elif n == "books": # as it looks with two of them bought
				main.st.s.cr = 9000
				main.st.buy("water")
				main.st.buy("lobster")
				main.ui.open_sheet(main.venues.holdings)
			else:
				main.ui.open_sheet(main.venues.metro.bind("R"))
			await wait(4)
			await shot(n)
			main.ui.close_sheet()
			continue
		if n.begins_with("who-"): # who-nan: a contact from close by, by day
			for c in main.contacts:
				if c.data.id == n.substr(4):
					main.st.s.min = 16 * 60.0
					c.node.position = Vector3(c.data.x, 0, c.data.z)
					at(c.data.x + 1.1, c.data.z + 2.2, 0.0, 0.12, 6.0)
					main.yaw = -0.5
					await wait(12)
			await shot(n)
			continue
		var v: Array = VIEWS[n]
		main.st.s.min = v[5] * 60.0
		at(v[0], v[1], v[2], v[3], v[4])
		await wait(14)
		await shot(n)
		print("  t=%d s" % (Time.get_ticks_msec() / 1000)); print("  draws %d  tris %dk  objects %d  frame %d ms" % [
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			int(1000.0 * main.get_process_delta_time())])
	OS.kill(OS.get_process_id()) # quitting normally is very slow on software Vulkan

## Room, optionally with how far in and where to look: in-club:yaw:depth:to the right
func _inside(n: String) -> void:
	var a := n.split(":")
	var id := a[0]
	if not main.City.PLACES.has(id):
		for d in main.city.doors:
			if main.city.doors[d].room == id:
				id = d
				break
	main.st.s.min = 22 * 60.0
	main.st.s.loft = "mine" in OS.get_cmdline_user_args()
	main.enter_room(id)
	main.dist = 7.5
	main.pitch = 0.22
	if a.size() > 1:
		main.yaw = float(a[1])
	if a.size() > 2:
		main.player.position.z -= float(a[2])
		main.player.position.x += float(a[3]) if a.size() > 3 else 0.0
		main._focus = main.player.position
