extends RefCounted
## A readable log of one session, for finding out what went wrong: `logs/chromeside-<date>_<time>.log` in the folder with the save.
## Every line is handed to the system at once, so that a crash does not lose the last ones. The files stay on this computer. Paths to the
## home folder and the name of its user are taken out, and the name of the character is never written.
##
## A session that was closed has CLOSED near its end. One without it crashed, froze, was killed, or is still open:
## the next session says so in its first lines and repeats the end of the old one.

const DIR := "user://logs"
const PREFIX := "chromeside-"
const KEEP := 12 # sessions, with this one
const CLOSED := "Closed: "
const LIMIT := 2_000_000 # bytes in one file; after that only the end is noted
const EVERY := 30.0 # seconds between two notes on frame rate and memory
const LONG := 0.25 # seconds, a frame that is felt as a hitch
const LOW := 30.0 # frames per second
const STUCK := 5000 # milliseconds without a frame
const LEVELS := ["Low", "Medium", "High", "Ultra"]

## Hears what the engine and the scripts report. This can come from any thread.
class Ear extends Logger:
	var book: WeakRef

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		var b = book.get_ref()
		if b:
			b.trouble("Warning" if type == ERROR_TYPE_WARNING else "Error", "%s:%d" % [file, line], "%s  (%s at %s:%d)" % [rationale if rationale else code, function, file, line])

var path := ""
## Where the player is, in a few words. Set by main.gd, since a report can come from another thread.
var place := "title screen"

var _f: FileAccess
var _size := 0
var _lock := Mutex.new()
var _ear: Ear
var _busy := false # an error while writing must not be written
var _hide := {} # text -> what is written instead
var _met := {} # place in the code and text -> how often it was reported
var _errors := 0
var _warnings := 0
var _begun := 0

var _watch: Thread
var _open := false
var _beat := 0 # when the last frame began, in milliseconds. 0 while nobody expects one

var _last := 0 # the same in microseconds
var _frames := 0
var _span := 0.0
var _worst := 0.0
var _short := [0, 0.0] # frames and seconds of the last few seconds
var _slow := false
var _long_t := -100.0
var _more := 0 # long frames since the last one that was written
var _saved := 0
var _was_saved := true

func open() -> void:
	_begun = Time.get_ticks_msec()
	for v in ["HOME", "USERPROFILE"]:
		var home := OS.get_environment(v).rstrip("/\\")
		if home.length() > 2:
			_hide[home] = "~"
			_hide[home.replace("\\", "/")] = "~"
	DirAccess.make_dir_recursive_absolute(DIR)
	var old := sessions()
	var stamp := Time.get_datetime_string_from_system().replace("T", "_").replace(":", "-")
	path = "%s/%s%s.log" % [DIR, PREFIX, stamp]
	var n := 2
	while FileAccess.file_exists(path):
		path = "%s/%s%s_%d.log" % [DIR, PREFIX, stamp, n]
		n += 1
	_f = FileAccess.open(path, FileAccess.WRITE)
	if _f == null: # a full or locked disk is no reason not to play
		return
	_open = true
	_ear = Ear.new()
	_ear.book = weakref(self)
	OS.add_logger(_ear)
	_system()
	if old:
		_look_back(DIR.path_join(old[-1]))
	for i in old.size() - KEEP + 1:
		DirAccess.remove_absolute(DIR.path_join(old[i]))
	_watch = Thread.new()
	_watch.start(_guard.bind(weakref(self)), Thread.PRIORITY_LOW)

## The files of all sessions, oldest first.
static func sessions() -> Array:
	var all := Array(DirAccess.get_files_at(DIR)).filter(func(f): return f.begins_with(PREFIX) and f.ends_with(".log"))
	all.sort()
	return all

func note(text: String) -> void:
	_lock.lock()
	if _open and not _busy:
		_busy = true
		if _size < LIMIT:
			_put(text)
			if _size >= LIMIT:
				_put("This log is full. Only the end of the session will be added.")
		_busy = false
	_lock.unlock()

func _put(text: String) -> void:
	var line := "%s  %s\n" % [Time.get_time_string_from_system(), clean(text)]
	_f.store_string(line)
	_f.flush()
	_size += line.length()

## Takes out what tells who is playing.
func clean(text: String) -> String:
	for h in _hide:
		text = text.replace(h, _hide[h])
	if _homes == null:
		_homes = RegEx.create_from_string("(?i)(/home/|/Users/|[a-z]:[/\\\\]+Users[/\\\\]+)[^/\\\\\\s\"':]+")
	return _homes.sub(text, "~", true)

var _homes: RegEx

## The same report over and over is written three times, and then at 10, 100, 1000 and so on.
func trouble(kind: String, where: String, text: String) -> void:
	_lock.lock()
	if _busy:
		_lock.unlock()
		return
	if kind == "Error":
		_errors += 1
	else:
		_warnings += 1
	var key := where + text
	var n: int = _met.get(key, 0) + 1
	_met[key] = n
	_lock.unlock()
	if n <= 3 or n in [10, 100, 1000, 10000, 100000]:
		note("%s: %s%s  In: %s" % [kind, text, "  %d times now." % n if n > 3 else "", place])

## The player is somewhere else now.
func at(where: String) -> void:
	if where != place:
		place = where
		note("Now in: " + where)

func saved(ok: bool) -> void:
	if ok:
		_saved = Time.get_ticks_msec()
		if not _was_saved:
			note("Saving works again")
	elif _was_saved:
		var code := FileAccess.get_open_error()
		note("Error: the life could not be saved (%s)" % (error_string(code) if code != OK else "is the disk full?"))
	_was_saved = ok

## Once a frame. `calm` is false while a door or the metro hides a pause on purpose.
func frame(calm: bool, focused: bool) -> void:
	if not _open:
		return
	var now := Time.get_ticks_usec()
	var dt := (now - _last) / 1e6
	var first := _last == 0
	_last = now
	_beat = now / 1000
	if first:
		return
	_frames += 1
	_span += dt
	_worst = maxf(_worst, dt)
	if dt > LONG:
		if now / 1e6 - _long_t > 5.0 and (dt > 2.0 or not _slow): # a low frame rate is told once, below
			note("Long frame: %d ms%s%s" % [dt * 1000, "" if calm else ", while changing places", " (and %d more since the last note)" % _more if _more else ""])
			_long_t = now / 1e6
			_more = 0
		else:
			_more += 1
	_short[0] += 1
	_short[1] += dt
	if _short[1] >= 5.0:
		var rate: float = _short[0] / _short[1]
		_short = [0, 0.0]
		if focused and not _slow and rate < LOW:
			_slow = true
			note("Low frame rate: %.1f a second  In: %s" % [rate, place])
		elif _slow and rate > LOW * 1.2:
			_slow = false
			note("Frame rate is fine again: %d a second" % rate)
	if _span >= EVERY:
		status()

## A part of the start-up begins. The last of these lines tells where a start got stuck.
func loading(what: String) -> void:
	note("Loading: %s (after %.1f s, graphics memory %d MB)" % [what, Time.get_ticks_msec() / 1000.0, graphics_memory() / 1048576])

## What the game holds in graphics memory now, in bytes. The monitor of the engine only knows it once a frame is drawn.
static func graphics_memory() -> int:
	var card := RenderingServer.get_rendering_device()
	return card.get_memory_usage(RenderingDevice.MEMORY_TOTAL) if card else 0

## Frame rate, memory and the last save.
func status() -> void:
	var said := PackedStringArray()
	if _span > 0.0:
		said.append("%.1f frames a second, longest %d ms" % [_frames / _span, _worst * 1000])
	said.append("memory %s" % memory())
	said.append("graphics memory %d MB" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576))
	said.append("%d draw calls" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	said.append("%d nodes" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if _saved:
		said.append("saved %d s ago" % ((Time.get_ticks_msec() - _saved) / 1000))
	note("Status: %s  In: %s" % [", ".join(said), place])
	_frames = 0
	_span = 0.0
	_worst = 0.0

## What the whole program holds where the system tells (Linux), otherwise what the engine counts itself.
static func memory() -> String:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ) if OS.get_name() == "Linux" else null
	while f:
		var line := f.get_line()
		if line.begins_with("VmRSS:"):
			return "%d MB" % (line.to_int() / 1024)
		if line == "":
			break
	return "%d MB (engine only)" % (OS.get_static_memory_usage() / 1048576)

## Ends the log. Only the first reason counts.
func close(why: String) -> void:
	if not _open:
		return
	if _span > 1.0:
		status()
	_lock.lock()
	_open = false
	OS.remove_logger(_ear)
	var s := (Time.get_ticks_msec() - _begun) / 1000
	_put("%s%s, after %d h %d min %d s. Errors: %d, warnings: %d" % [CLOSED, why, s / 3600, s / 60 % 60, s % 60, _errors, _warnings])
	_f.close()
	_lock.unlock()
	if _watch:
		_watch.wait_to_finish()

func _system() -> void:
	note("Chromeside build %s, %s" % [ProjectSettings.get_setting("application/config/version", "?"), Time.get_date_string_from_system()])
	var ram := OS.get_memory_info()
	var system := OS.get_distribution_name()
	if not system.contains(OS.get_version()):
		system += " " + OS.get_version()
	note("System: %s, %s, %d threads, %.1f GB memory (%.1f GB free)" % [system, OS.get_processor_name().strip_edges(), OS.get_processor_count(), ram.physical / 1073741824.0, ram.available / 1073741824.0])
	note("Graphics: %s (%s), %s %s, %s, Godot %s" % [RenderingServer.get_video_adapter_name(), ["other", "built into the processor", "graphics card", "virtual", "software"][clampi(RenderingServer.get_video_adapter_type(), 0, 4)], RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_api_version(), RenderingServer.get_current_rendering_method(), Engine.get_version_info().string])
	var screens := PackedStringArray()
	for i in DisplayServer.get_screen_count():
		var size := DisplayServer.screen_get_size(i)
		var rate := DisplayServer.screen_get_refresh_rate(i)
		screens.append("%dx%d at %s Hz" % [size.x, size.y, roundi(rate) if rate > 0.0 else "unknown"])
	note("Display: %s, desktop %s %s, %s, frame cap %d" % [DisplayServer.get_name(), OS.get_environment("XDG_CURRENT_DESKTOP"), OS.get_environment("XDG_SESSION_TYPE"), " and ".join(screens), Engine.max_fps])

## Says how the session before this one ended, if nobody closed it.
func _look_back(old: String) -> void:
	var lines := _tail(old, 6000)
	if lines.is_empty() or Array(lines).any(func(l): return l.contains("  " + CLOSED)):
		return
	note("The session before this one was never closed: it crashed, froze, was killed, or is still open. Its last lines (%s):" % old.get_file())
	for l in lines.slice(-6):
		note("    | " + l)

static func _tail(file: String, bytes: int) -> PackedStringArray:
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		return []
	f.seek(maxi(f.get_length() - bytes, 0))
	return f.get_buffer(bytes).get_string_from_utf8().strip_edges().split("\n", false)

## Runs beside the game and notices when no frame comes any more, which the game itself could not write down.
static func _guard(ref: WeakRef) -> void:
	var stuck := 0
	var named := false
	while true:
		OS.delay_msec(200)
		var b = ref.get_ref()
		if b == null or not b._open:
			return
		if not named: # asking for the driver can take a while
			named = true
			var driver := OS.get_video_adapter_driver_info()
			b.note("Graphics driver: %s" % (" ".join(driver) if driver else "unknown"))
		var beat: int = b._beat
		if beat == 0:
			continue
		if stuck and beat != stuck:
			b.note("The game moves again, after %d s" % ((beat - stuck) / 1000))
			stuck = 0
		elif not stuck and Time.get_ticks_msec() - beat > STUCK:
			stuck = beat
			b.note("The game has not moved for %d s. Memory %s  In: %s" % [STUCK / 1000, memory(), b.place])
