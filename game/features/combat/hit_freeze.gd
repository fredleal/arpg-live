class_name HitFreeze
extends Node
## Holds the picture still for a moment, so that a hit on a group has weight. Only the drawing
## stops: the world ticks on, so a run and its recording are the same with it or without it. It
## goes by the time of the frames, not of the world.

## At most one freeze in this time, however many hits land.
const GAP_SECONDS := 0.4

var _left := 0.0
var _since := GAP_SECONDS
## The frame that shows the hit is drawn before the picture stops.
var _fresh := false


## Also while the game is paused: a picture that stood still then would not show the pause screen.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_since += delta
	if _fresh:
		_fresh = false
		return
	# While time is stopped a frame takes none, so a freeze would never end.
	RenderingServer.render_loop_enabled = _left <= 0.0 or Engine.time_scale == 0.0
	_left -= delta


func _exit_tree() -> void:
	stop()


func start(seconds: float) -> void:
	if _since < GAP_SECONDS:
		return
	_since = 0.0
	_left = seconds
	_fresh = true


func stop() -> void:
	_left = 0.0
	_fresh = false
	RenderingServer.render_loop_enabled = true


## Whether a freeze is about to begin or goes on.
func waiting() -> bool:
	return _left > 0.0
