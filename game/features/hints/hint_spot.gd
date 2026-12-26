class_name HintSpot
extends RefCounted
## Finds a place on the screen for a hint that covers nothing that is taken, in screen units.

## Below the row of buttons at the top.
const TOP := 112.0
const EDGE := 16.0
const STEP := 16.0


## `kept` is where the hint is now: it stays there while that is free. `Vector2.INF` means none.
static func pick(screen: Vector2, size: Vector2, taken: Array[Rect2], kept: Vector2) -> Vector2:
	if kept.is_finite() and _is_free(screen, Rect2(kept, size), taken):
		return kept
	var columns: Array[float] = [(screen.x - size.x) / 2, EDGE, screen.x - size.x - EDGE]
	var y := TOP
	while y + size.y <= screen.y - EDGE:
		for x: float in columns:
			if _is_free(screen, Rect2(x, y, size.x, size.y), taken):
				return Vector2(x, y)
		y += STEP
	return Vector2.INF


static func _is_free(screen: Vector2, area: Rect2, taken: Array[Rect2]) -> bool:
	if not Rect2(Vector2.ZERO, screen).encloses(area):
		return false
	return not taken.any(func(each: Rect2) -> bool: return area.intersects(each))
