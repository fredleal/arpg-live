extends Node
## Autoload that only `task measure` adds, to a copy of the game (docs/metrics.md): it lets the open
## scene run for a fixed number of ticks, pauses it and prints what one frame of it draws.

## Half a second: the scene is set up and moving.
const SETTLE_TICKS := 30
## Frames between the pause and the reading, so that the counters are of the paused picture.
const DRAWN_FRAMES := 5

var _scene: Node
var _ticks := 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# Before the first scene is in the tree: the game is measured as published, without the panel.
func _enter_tree() -> void:
	# Drawing without a graphics card is slow, and nobody sees the frames before the pause.
	RenderingServer.render_loop_enabled = false
	var query := str(JavaScriptBridge.eval("window.location.search"))
	DeveloperTools.enabled = not SceneCatalog.requested_name(query).is_empty()


func _physics_process(_delta: float) -> void:
	# A scene asked for in the address opens after the game: its ticks count from there.
	if get_tree().current_scene != _scene:
		_scene = get_tree().current_scene
		_ticks = 0
	_ticks += 1
	# Some frames before the pause too: a scene can show what the last frame drew.
	if _ticks == SETTLE_TICKS - DRAWN_FRAMES:
		RenderingServer.render_loop_enabled = true
	if _ticks == SETTLE_TICKS:
		_report()


func _report() -> void:
	get_tree().paused = true
	# What moves also while paused, such as the light of the title, stops at this tick.
	get_tree().call_group("moves_while_paused", "set_process", false)
	# Measured times are text of a changing length, and each letter is drawn.
	for readout: Node in get_tree().root.find_children("*", "Label", true, false):
		if readout is TimeReadout:
			readout.set_process(false)
			readout.text = "Times are not measured here"
	for frame in DRAWN_FRAMES:
		await get_tree().process_frame
	var numbers := {
		"objects": _read(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"draw_calls": _read(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": _read(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		# Without this probe.
		"nodes": _read(Performance.OBJECT_NODE_COUNT) - 1,
	}
	print("METRICS ", JSON.stringify(numbers))


func _read(monitor: Performance.Monitor) -> int:
	return int(Performance.get_monitor(monitor))
