class_name TimeReadout
extends Label
## Measures the time from one frame to the next and the time of each tick of one world, and shows
## both for the last 5 seconds. It only reads the clock, so it changes nothing in the run.

const TICK_USEC := 1_000_000.0 / 60
## Rewriting the text on every frame would be hard to read, and would add to what it measures.
const REFRESH_USEC := 500_000

var _frames := TimeWindow.new()
var _ticks := TimeWindow.new()
var _last_frame := 0
var _refreshed_at := 0


func watch(world: World) -> void:
	world.tick_timed.connect(func(usec: int) -> void: _ticks.add(Time.get_ticks_usec(), usec))


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _last_frame > 0:
		_frames.add(now, now - _last_frame)
	_last_frame = now
	if is_visible_in_tree() and now - _refreshed_at >= REFRESH_USEC:
		refresh()


func refresh() -> void:
	_refreshed_at = Time.get_ticks_usec()
	_frames.forget_old(_refreshed_at)
	_ticks.forget_old(_refreshed_at)
	var lines := PackedStringArray(
		[
			"Frame ms: " + _describe(_frames, "%.1f"),
			"Tick ms: " + _describe(_ticks, "%.3f"),
			"Ticks over 1/60 s: %d" % _ticks.count_over(TICK_USEC),
		]
	)
	text = "\n".join(lines)


func _describe(window: TimeWindow, number: String) -> String:
	var values := [window.average(), window.percentile_95(), window.worst()]
	var shown := values.map(func(usec: float) -> String: return number % (usec / 1000.0))
	return "avg %s  p95 %s  worst %s" % shown
