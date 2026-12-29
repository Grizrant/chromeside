extends SubViewportContainer
## The character being made, on the right of the title screen: dressed and combed as chosen, and slowly turning.

const Person := preload("res://scripts/character.gd")
const State := preload("res://scripts/state.gd")
const TURN := 0.45 # radians per second

var _view := SubViewport.new()
var _who: Node3D
var _want := {} # the life to show, once its models are loaded

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	anchor_left = 0.68
	anchor_right = 0.98
	anchor_top = 0.04
	anchor_bottom = 1.0
	_view.own_world_3d = true
	_view.transparent_bg = true
	add_child(_view)
	var around := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.025, 0.08, 0.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c9c4ff")
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	around.environment = e
	_view.add_child(around)
	for light in [[Vector3(-0.5, 0.6, 0), Color("fff1e0"), 1.1], [Vector3(-0.2, 2.6, 0), Color("ff4fa0"), 0.7], [Vector3(-0.2, -2.3, 0), Color("35f2e0"), 0.6]]:
		var l := DirectionalLight3D.new()
		l.rotation = light[0]
		l.light_color = light[1]
		l.light_energy = light[2]
		_view.add_child(l)
	var cam := Camera3D.new()
	cam.fov = 24.0
	cam.position = Vector3(0, 1.75, 8.6)
	cam.rotation.x = -0.02
	_view.add_child(cam)

func show_life(choice: Dictionary) -> void:
	_want = State.dressed({"look": choice.look, "jk": choice.jk, "hair": choice.hair, "hc": choice.hc}, "fit:" + choice.fit)
	Person.fetch(State.model(_want))

## Somebody from a save, in what they wear there.
func show_saved(save_: Dictionary) -> void:
	_want = save_.duplicate()
	Person.fetch(State.model(_want))

func _process(dt: float) -> void:
	var on := is_visible_in_tree()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		if _who: # nothing is kept in memory during play
			_who.free()
			_who = null
		return
	_view.msaa_3d = get_viewport().msaa_3d # as the city: another setting makes the graphics card prepare everything twice
	if _want and Person.fetched(State.model(_want)):
		if not _who:
			_who = Person.new()
			_view.add_child(_who)
		_who.setup(State.model(_want), State.top_colour(_want), Color("35f2e0"), State.low_colour(_want))
		_want = {}
	if _who:
		_who.rotation.y += dt * TURN
		_who.animate(dt, 0.0)
