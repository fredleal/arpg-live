class_name SkillButton
extends Control
## The button of a skill on the screen, with what is left of its cooldown. It answers a touch of
## any finger, so that it also works while another one holds the floor.

signal pressed

const BACK := Color(0, 0, 0, 0.55)
const READY := Color(0.3, 0.75, 1)
const WAITING := Color(1, 1, 1, 0.3)
const FONT_SIZE := 34
const RING := 8.0

## The key of the text on it (`texts.csv`).
@export var title: String

## The part of the cooldown still to wait, from 0 to 1.
var waiting := 0.0


## The GUI gives a touch of any finger to the control on top, so a panel over the button keeps it.
func _gui_input(event: InputEvent) -> void:
	if is_press(event):
		pressed.emit()
		accept_event()


## Whether a finger or the mouse goes down. A touch also arrives as an emulated click, which the
## touch has already answered.
static func is_press(event: InputEvent) -> bool:
	var touch := event as InputEventScreenTouch
	if touch != null:
		return touch.pressed
	var click := event as InputEventMouseButton
	if click == null or click.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	return click.button_index == MOUSE_BUTTON_LEFT and click.pressed


## `left` of the `cooldown` ticks are still to wait.
func show_cooldown(left: int, cooldown: int) -> void:
	waiting = float(left) / maxi(cooldown, 1)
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
	var text := tr(title)
	# A long word on a small button gets smaller letters, so that the ring does not cut it.
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var font_size := mini(FONT_SIZE, floori(FONT_SIZE * (size.x - 2.0 * RING) / wide))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)
