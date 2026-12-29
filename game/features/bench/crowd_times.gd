class_name CrowdTimes
extends RefCounted
## The frame times of the crowd scene, from its first frame to 10 seconds later, and the text they
## give. Everything is in microseconds.

## Left out: building the crowd would count as a slow frame.
const WARMUP_USEC := 1_000_000
const LENGTH_USEC := 10_000_000

var _frames := PackedFloat64Array()
var _started_at := -1
var _last := 0


## Call it on every frame with the time of the frame.
func add(now: int) -> void:
	if is_done():
		return
	if _started_at < 0:
		_started_at = now
	elif _last - _started_at >= WARMUP_USEC:
		_frames.append(now - _last)
	_last = now


func is_done() -> bool:
	return not _frames.is_empty() and _last - _started_at >= LENGTH_USEC


func seconds_left() -> int:
	var passed := _last - _started_at if _started_at >= 0 else 0
	return maxi(0, ceili((LENGTH_USEC - passed) / 1_000_000.0))


func count() -> int:
	return _frames.size()


## The result, one line each. Only once `is_done`.
func lines() -> PackedStringArray:
	var average := Stats.average(_frames) / 1000.0
	var worst := 0.0
	for frame in _frames:
		worst = maxf(worst, frame / 1000.0)
	return PackedStringArray(
		[
			"Average: %.1f ms (%d fps)" % [average, roundi(1000.0 / average)],
			"Slowest 5%%: %.1f ms or more" % (Stats.percentile_95(_frames) / 1000.0),
			"Slowest frame: %.1f ms" % worst,
			"Frames: %d" % count(),
		]
	)


## The result to paste somewhere. It says nothing about the player or the device but the screen.
func text(size: int, screen: Vector2i, version: String) -> String:
	var all := PackedStringArray(["Crowd: %d enemies" % size])
	all.append_array(lines())
	all.append("Screen: %dx%d" % [screen.x, screen.y])
	all.append("Version: " + version)
	return "\n".join(all)
