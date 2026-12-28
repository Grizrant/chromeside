extends Logger
## Gets the game going again when the graphics driver gives up. The engine only reports that error and then waits for ever,
## which looks like a loading picture that never ends. On Windows the game starts once more with Direct3D 12 and low
## settings, and stays with Direct3D 12 on this computer if that works. Otherwise it says what is wrong and closes.

const FILE := "user://graphics.cfg"
const SAID := "Couldn't submit to Vulkan queue"
const AFTER := "--after-failure" # this start follows one that failed
const AGAIN := "--direct3d" # this start follows from FILE

var _book # the session log: nothing may be told after this
var _done := false
var _lock := Mutex.new()

func _init(book) -> void:
	_book = book

## The last start failed: begin with low settings, whatever the save says.
static func failed_before() -> bool:
	return AFTER in OS.get_cmdline_user_args()

## True when the game is starting anew with Direct3D 12, because Vulkan failed here earlier: stop loading.
static func switch() -> bool:
	var args := OS.get_cmdline_user_args()
	if OS.get_name() != "Windows" or AFTER in args or AGAIN in args or RenderingServer.get_current_rendering_driver_name() != "vulkan":
		return false
	var f := ConfigFile.new()
	return f.load(FILE) == OK and f.get_value("graphics", "direct3d", false) and _start(AGAIN)

static func _start(why: String) -> bool:
	return OS.create_process(OS.get_executable_path(), ["--rendering-driver", "d3d12", "--", why]) > 0

## Can come from any thread.
func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
	if not (rationale.begins_with(SAID) or code.begins_with(SAID)):
		return
	_lock.lock()
	var first := not _done
	_done = true
	_lock.unlock()
	if first:
		_give_up(rationale if rationale else code)

func _give_up(why: String) -> void:
	var f := ConfigFile.new()
	var again := OS.get_name() == "Windows" and not failed_before() and not AGAIN in OS.get_cmdline_user_args()
	f.set_value("graphics", "direct3d", again)
	f.save(FILE)
	_book.note("Error: %s The graphics driver gave up, so the game %s" % [why, "starts again with Direct3D 12 and low settings" if again else "closes"])
	if not (again and _start(AFTER)):
		OS.alert("The graphics driver stopped, most likely because it ran out of graphics memory.\n\nClose other programs, update the graphics driver and start the game again. Low graphics on the title screen need the least memory.", "Chromeside")
	OS.kill(OS.get_process_id()) # the engine cannot close by itself any more
