class_name MapMark
extends Control
## One thing on the small map: its shape tells what it is, also to someone who does not see its
## color. It only draws.

enum Shape { DOT, CROSS, SQUARE, FRAME }

const EDGE := Color(0.05, 0.05, 0.08)
const EDGE_WIDTH := 2.0

@export var shape := Shape.SQUARE:
	set(value):
		shape = value
		queue_redraw()
@export var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()


## A dark edge first: in gray, a mark can be as light as the floor under it.
func _draw() -> void:
	_draw_shape(EDGE, EDGE_WIDTH)
	_draw_shape(color, 0.0)


## `grown` pixels larger on each side.
func _draw_shape(paint: Color, grown: float) -> void:
	match shape:
		Shape.DOT:
			draw_circle(size / 2, size.x / 2 + grown, paint)
		Shape.CROSS:
			var width := size.x / 4 + grown * 2
			draw_line(Vector2.ZERO, size, paint, width)
			draw_line(Vector2(size.x, 0), Vector2(0, size.y), paint, width)
		Shape.SQUARE:
			draw_rect(Rect2(Vector2.ZERO, size).grow(grown), paint)
		Shape.FRAME:
			draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2), paint, false, 2.0 + grown * 2)
