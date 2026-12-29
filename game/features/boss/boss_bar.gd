class_name BossBar
extends Control
## The health of a boss as a long bar with a sign at the half, where it changes. It only draws.

const BACK := Color(0, 0, 0, 0.6)
const FILL := Color(0.9, 0.2, 0.15)
const SIGN := Color(1, 1, 1)
## Pixels of the sign at the half, which also sticks out above and below the bar.
const SIGN_WIDTH := 4.0
const SIGN_OVER := 4.0

var _share := 1.0


## Null hides the bar.
func show_health(health: Health) -> void:
	visible = health != null
	if health == null:
		return
	var now := float(health.current) / health.maximum
	if now != _share:
		_share = now
		queue_redraw()


## What of the bar is filled, from 0 to 1.
func share() -> float:
	return _share


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	# From the right, like the text above it.
	var filled := size.x * _share
	draw_rect(Rect2(size.x - filled, 0, filled, size.y), FILL)
	var middle := (size.x - SIGN_WIDTH) / 2
	draw_rect(Rect2(middle, -SIGN_OVER, SIGN_WIDTH, size.y + SIGN_OVER * 2), SIGN)
