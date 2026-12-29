class_name PhoneTimes
extends CrowdTimes
## The frame times of the phone test: measured as `CrowdTimes` does, for a length of its own.

var _length: int


## `length` is in microseconds and counts from the first frame, the warm up included.
func _init(length: int) -> void:
	_length = length


func is_done() -> bool:
	return not _frames.is_empty() and _last - _started_at >= _length


func seconds_left() -> int:
	var passed := _last - _started_at if _started_at >= 0 else 0
	return maxi(0, ceili((_length - passed) / 1_000_000.0))


## The time of each measured frame.
func frames() -> PackedFloat64Array:
	return _frames
