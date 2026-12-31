extends "res://scripts/minigames.gd".Game
## The lock of the Chromewire: a spark runs round each ring, and SPACE stops it in the gap. The trace keeps counting.

const HALF := 0.36 # half the gap, in radians
var rings := 3
var left_ring := 0
var misses := 0
var spare := false
var then: Callable # called with the number of misses once it is open
var missed: Callable # called for every miss, may be empty
var clock: Callable # a line about the time that is left, may be empty
var dial: Dial


class Dial extends Control:
	var gaps: Array[float] = []
	var at := 0
	var angle := 0.0
	var bad := 0.0

	func _draw() -> void:
		var c := size * 0.5
		var step := (minf(size.x, size.y) * 0.5 - 44.0) / gaps.size()
		for k in gaps.size():
			var r := 34.0 + step * (gaps.size() - k)
			var hue := Color("7fd6a2") if k < at else (Color("f1f2f4").lerp(Color("f4705c"), bad) if k == at else Color("4a515c"))
			draw_arc(c, r, gaps[k] + HALF, gaps[k] + TAU - HALF, 72, hue, 7.0 if k == at else 4.0, true)
			if k < at: # the way in
				draw_line(c + Vector2.from_angle(gaps[k]) * (r + step * 0.5), c + Vector2.from_angle(gaps[k]) * (r - step * 0.5), Color("7fd6a2"), 4.0, true)
			elif k == at:
				for s in [-HALF, HALF]:
					var d := Vector2.from_angle(gaps[k] + s)
					draw_line(c + d * (r - 9), c + d * (r + 9), Color("f2b35b"), 4.0, true)
				var p := c + Vector2.from_angle(angle) * r
				draw_circle(p, 15.0, Color(1, 1, 1, 0.18))
				draw_circle(p, 8.0, Color.WHITE)
		draw_circle(c, 24.0, Color("7fd6a2") if at >= gaps.size() else Color("262a31"))
		draw_arc(c, 24.0, 0, TAU, 40, Color("f1f2f4"), 2.0, true)


func brief() -> void:
	how = "A spark runs round each ring. Stop it in the gap, ring by ring, to open the lock."
	keys = "Space, or the button, when the spark crosses the gap."

func setup() -> void:
	spare = st.friend("kaz")
	dial = Dial.new()
	dial.custom_minimum_size = Vector2(0, 330)
	for k in rings:
		dial.gaps.append(randf() * TAU)
	dial.angle = dial.gaps[0] + PI
	add_child(dial)
	btn("Stop the spark  (Space)", stop, self)
	add_child(status)
	_tell("Stop the spark in the gap.")

func _tell(what: String) -> void:
	status.text = what

func speed() -> float:
	return (2.3 + 0.28 * dial.at) * (1.0 if dial.at % 2 == 0 else -1.0)

func _process(dt: float) -> void:
	if over:
		return
	dial.angle = wrapf(dial.angle + speed() * minf(dt, 0.05), 0.0, TAU)
	dial.bad = move_toward(dial.bad, 0.0, dt * 3.0)
	dial.queue_redraw()
	if clock.is_valid():
		var line: String = clock.call()
		if status.text.get_slice("\n", 1) != line:
			status.text = "%s\n%s" % [status.text.get_slice("\n", 0), line]

func key(code: int) -> void:
	if code in [KEY_SPACE, KEY_E, KEY_ENTER, KEY_KP_ENTER]:
		stop()

func stop() -> void:
	if over:
		return
	if absf(angle_difference(dial.angle, dial.gaps[dial.at])) <= HALF:
		dial.at += 1
		main.audio.beep(420 + dial.at * 110, 0.12)
		if dial.at == rings:
			dial.queue_redraw()
			finish()
			return
		dial.angle = dial.gaps[dial.at] + PI
		_tell("Ring %d of %d." % [dial.at + 1, rings])
	elif spare:
		spare = false
		_tell("Kaz's trick absorbs the error.")
	else:
		misses += 1
		dial.bad = 1.0
		main.audio.beep(150, 0.15, true)
		_tell("Missed the gap. They heard that.")
		if missed.is_valid():
			missed.call()

## Closes the panel first, so that `then` may open another one.
func finish() -> void:
	over = true
	main.ui.close_sheet()
	then.call(misses)
