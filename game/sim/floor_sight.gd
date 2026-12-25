class_name FloorSight
extends RefCounted
## Pure rule: whether the straight line between two points stays on the floor of a `FloorMap`.

## Meters. A shorter part of a line inside a wall is float rounding at a corner.
const SLACK := 0.001


static func is_clear(map: FloorMap, from: Vector2, to: Vector2) -> bool:
	# Always measured from the same end, so that rounding cannot make one see and not the other.
	if to < from:
		return is_clear(map, to, from)
	# The line is cut where it crosses from tile to tile, as fractions of its length. The next cut
	# of each axis is kept, and the nearer one is taken, so that no list has to be built and sorted.
	var across := _Crossings.new(from.x - map.origin.x, to.x - map.origin.x)
	var down := _Crossings.new(from.y - map.origin.y, to.y - map.origin.y)
	var length := from.distance_to(to)
	var last := 0.0
	while last < 1.0:
		var nearer := across if across.next <= down.next else down
		var cut := nearer.next
		nearer.advance()
		if (cut - last) * length > SLACK and not map.is_floor(from.lerp(to, (last + cut) * 0.5)):
			return false
		last = cut
	return true


## The cuts of a line on one axis, from its start to its end.
class _Crossings:
	## The fraction of the length where the next cut is: 1 when no more grid lines come.
	var next := 1.0

	var _start: float
	var _span: float
	var _line: int
	var _step: int
	var _left: int

	func _init(start: float, end: float) -> void:
		_start = start
		_span = end - start
		var first := floori(minf(start, end)) + 1
		var final := ceili(maxf(start, end)) - 1
		_left = maxi(final - first + 1, 0)
		_step = 1 if end >= start else -1
		_line = first if end >= start else final
		advance()

	func advance() -> void:
		if _left == 0:
			next = 1.0
			return
		next = (_line - _start) / _span
		_line += _step
		_left -= 1
