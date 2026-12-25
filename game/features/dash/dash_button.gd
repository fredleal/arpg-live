class_name DashButton
extends Control
## The dash button on the screen, with what is left of the cooldown. It answers a touch of any
## finger, so that it also works while another one holds the floor.

signal pressed

const BACK := Color(0, 0, 0, 0.55)
const READY := Color(0.3, 0.75, 1)
const WAITING := Color(1, 1, 1, 0.3)
const FONT_SIZE := 34
const RING := 8.0

## The part of the cooldown still to wait, from 0 to 1.
var waiting := 0.0


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch and touch.pressed and is_visible_in_tree():
		if get_global_rect().has_point(touch.position):
			pressed.emit()
			get_viewport().set_input_as_handled()


## A touch also arrives as an emulated click, which `_input` has already answered.
func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if click.device != InputEvent.DEVICE_ID_EMULATION:
			pressed.emit()


## Hidden while `dasher` is null.
func show_dash(dasher: SimActor, tick: int) -> void:
	visible = dasher != null
	if dasher == null:
		return
	var left := 0 if dasher.dash == null else maxi(dasher.dash.ready - tick, 0)
	waiting = float(left) / maxi(dasher.stats.dash.cooldown_ticks, 1)
	queue_redraw()


func _draw() -> void:
	var middle := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - RING
	draw_circle(middle, radius, BACK)
	var from := -PI / 2.0
	var color := READY if waiting <= 0.0 else WAITING
	# The ring closes again as the cooldown runs out.
	draw_arc(middle, radius, from, from + TAU * (1.0 - waiting), 48, color, RING, true)
	var font := get_theme_default_font()
	var at := Vector2(0, middle.y + FONT_SIZE * 0.35)
	var text := tr("DASH")
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, FONT_SIZE, color)
