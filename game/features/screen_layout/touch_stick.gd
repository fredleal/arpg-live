class_name TouchStick
extends Control
## The faint stick under a thumb that walks. There is nothing until a thumb is down.

const RADIUS := 70.0
const KNOB := 28.0
const FAINT := Color(0.92, 0.87, 0.74, 0.25)

var _from := Vector2.ZERO
var _to := Vector2.ZERO


## Null hides it.
func follow(moves: TouchMoves) -> void:
	var thumbs := [] if moves == null else moves.thumbs()
	visible = not thumbs.is_empty()
	if visible:
		_from = thumbs[0].from
		_to = thumbs[0].to
		queue_redraw()


func _draw() -> void:
	draw_arc(_from, RADIUS, 0, TAU, 48, FAINT, 2.0, true)
	draw_circle(_from + (_to - _from).limit_length(RADIUS - KNOB), KNOB, FAINT)
