class_name LowHealthEdge
extends Control
## Darkens the edge of the screen in red while the health of the hero is low.

const DEEP := 90.0
const RED := Color(0.55, 0.02, 0.02, 0.6)

var low := false:
	set(on):
		if on != low:
			low = on
			queue_redraw()


func _draw() -> void:
	if not low:
		return
	var outer := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	var inner := Rect2(Vector2.ZERO, size).grow(-DEEP)
	var within := [
		inner.position,
		Vector2(inner.end.x, inner.position.y),
		inner.end,
		Vector2(inner.position.x, inner.end.y),
	]
	var clear := Color(RED, 0.0)
	for side in 4:
		var next := (side + 1) % 4
		var points := PackedVector2Array([outer[side], outer[next], within[next], within[side]])
		draw_polygon(points, PackedColorArray([RED, RED, clear, clear]))
