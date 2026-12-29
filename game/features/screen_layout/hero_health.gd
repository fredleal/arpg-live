class_name HeroHealth
extends Control
## The health of the hero, in the bar at the bottom or at the top left for touch. Its pointed
## end gives it a shape of its own, so that it is not taken for that of an enemy. It pulses when
## it is low.

const LOW := 0.3
const GROUND := Color(0.07, 0.06, 0.05, 0.85)
const BLOOD := Color(0.72, 0.13, 0.1)
const BONE := Color(0.92, 0.87, 0.74)
const GOLD := Color(0.66, 0.53, 0.27)
const TIP := 10.0
## Where it waits while it is not shown: hints and signs keep off every control.
const AWAY := Vector2(-1000, -1000)

var _health: Health


static func is_low(health: Health) -> bool:
	return health.current < health.maximum * LOW


## Null hides it.
func show_health(health: Health, place: Rect2) -> void:
	_health = health
	visible = health != null
	position = place.position if visible else AWAY
	size = place.size
	queue_redraw()


func _draw() -> void:
	if _health == null:
		return
	draw_colored_polygon(_shape(1.0), GROUND)
	var fill := BLOOD
	if is_low(_health):
		fill = BLOOD.lightened(0.3 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)))
	if _health.current > 0:
		draw_colored_polygon(_shape(float(_health.current) / _health.maximum), fill)
	var line := _shape(1.0)
	line.append(line[0])
	draw_polyline(line, GOLD, 1.0, true)
	var text := "%d / %d" % [_health.current, _health.maximum]
	var font := get_theme_default_font()
	var letters := roundi(size.y * 0.75)
	var at := Vector2(0, size.y - 5)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, letters, BONE)


func _shape(part: float) -> PackedVector2Array:
	var end := maxf(size.x * part, TIP + 1.0)
	return PackedVector2Array(
		[
			Vector2(0, size.y / 2),
			Vector2(TIP, 0),
			Vector2(end, 0),
			Vector2(end, size.y),
			Vector2(TIP, size.y),
		]
	)
