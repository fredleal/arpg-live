class_name FloorSight
extends RefCounted
## Pure rule: whether the straight line between two points stays on the floor of a `FloorMap`.

## Meters. A shorter part of a line inside a wall is float rounding at a corner.
const SLACK := 0.001


static func is_clear(map: FloorMap, from: Vector2, to: Vector2) -> bool:
	# Always measured from the same end, so that rounding cannot make one see and not the other.
	if to < from:
		return is_clear(map, to, from)
	# The line is cut where it crosses from tile to tile, as fractions of its length.
	var cuts: Array[float] = [0.0, 1.0]
	_add_crossings(cuts, from.x - map.origin.x, to.x - map.origin.x)
	_add_crossings(cuts, from.y - map.origin.y, to.y - map.origin.y)
	cuts.sort()
	var length := from.distance_to(to)
	for index in range(1, cuts.size()):
		if (cuts[index] - cuts[index - 1]) * length <= SLACK:
			continue
		if not map.is_floor(from.lerp(to, (cuts[index - 1] + cuts[index]) * 0.5)):
			return false
	return true


static func _add_crossings(cuts: Array[float], start: float, end: float) -> void:
	for line in range(floori(minf(start, end)) + 1, ceili(maxf(start, end))):
		cuts.append((line - start) / (end - start))
