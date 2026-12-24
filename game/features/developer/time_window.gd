class_name TimeWindow
extends RefCounted
## The times measured in the last 5 seconds. Everything is in microseconds, and zero when empty.

const LENGTH_USEC := 5_000_000

var _taken_at := PackedInt64Array()
var _durations := PackedFloat64Array()


## `now` is when the time was measured, and never goes back.
func add(now: int, duration: float) -> void:
	_taken_at.append(now)
	_durations.append(duration)
	forget_old(now)


func forget_old(now: int) -> void:
	while not _taken_at.is_empty() and now - _taken_at[0] > LENGTH_USEC:
		_taken_at.remove_at(0)
		_durations.remove_at(0)


func count() -> int:
	return _durations.size()


func count_over(limit: float) -> int:
	var over := 0
	for duration in _durations:
		if duration > limit:
			over += 1
	return over


func average() -> float:
	return 0.0 if _durations.is_empty() else Stats.average(_durations)


func percentile_95() -> float:
	return 0.0 if _durations.is_empty() else Stats.percentile_95(_durations)


func worst() -> float:
	var highest := 0.0
	for duration in _durations:
		highest = maxf(highest, duration)
	return highest
