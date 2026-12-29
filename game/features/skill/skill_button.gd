class_name SkillButton
extends Control
## The button of a skill on the screen, with its cooldown or charge and its lock. It answers a
## touch of any finger, so that it also works while another one holds the floor.

signal pressed
## The press is over. `drag` is how far the finger or the mouse moved since, in screen units.
signal let_go(drag: Vector2)

const BACK := Color(0, 0, 0, 0.55)
const READY := Color(0.3, 0.75, 1)
const WAITING := Color(1, 1, 1, 0.3)
const FONT_SIZE := 34
const RING := 8.0
const THIN := 2.0
const FULL := Color(1, 0.8, 0.25)
const DIMMED := Color(1, 1, 1, 0.3)
const KEY_SIZE := 24
const NOBODY := -2

## The key of the text on it (`texts.csv`).
@export var title: String

## The part of the cooldown still to wait, from 0 to 1.
var waiting := 0.0
## Drawn in the middle instead of the title.
var icon: Texture2D
## The key or gamepad button that does the same, or "" for touch.
var key := ""
var locked := false
## Whether it has no clock and fills instead.
var fills := false
## Drawn as a slot of the bar (`SlotFace`) instead of a round button.
var square := false
## Drawn for a touch screen: thin lines of bone and gold, and no letter of a key.
var touch := false
## Whether a hint names it by the number in `key`, which is then drawn on a touch screen too.
var numbered := false
## Drawn with a sword instead of the title.
var sword := false
## What is still to wait: seconds, or kills for one that fills.
var left := 0

## The finger that holds it, -1 for the mouse or `NOBODY`, and where it went down.
var _finger := NOBODY
var _from: Vector2


## The GUI gives a touch of any finger to the control on top, so a panel over the button keeps it.
func _gui_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var finger := touch.index if touch != null else -1
	if is_press(event):
		_finger = finger
		_from = event.position
		pressed.emit()
		accept_event()
	elif _is_release(event) and finger == _finger:
		_finger = NOBODY
		let_go.emit(event.position - _from)
		accept_event()


static func _is_release(event: InputEvent) -> bool:
	var touch := event as InputEventScreenTouch
	if touch != null:
		return not touch.pressed
	var click := event as InputEventMouseButton
	if click == null or click.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	return click.button_index == MOUSE_BUTTON_LEFT and not click.pressed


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


## `wait` of the `cooldown` ticks are still to wait.
func show_cooldown(wait: int, cooldown: int) -> void:
	waiting = float(wait) / maxi(cooldown, 1)
	left = wait if fills else ceili(float(wait) / Simulation.TICKS_PER_SECOND)
	queue_redraw()


func _draw() -> void:
	if square:
		SlotFace.draw(self)
		return
	var middle := size / 2.0
	var ring := THIN if touch else RING
	var radius := minf(size.x, size.y) / 2.0 - ring
	draw_circle(middle, radius, HeroHealth.GROUND if touch else BACK)
	var color := _ring_color()
	var from := -PI / 2.0
	# The ring closes again as the cooldown runs out, or as the charge fills.
	var part := 0.0 if locked else 1.0 - waiting
	draw_arc(middle, radius, from, from + TAU * part, 48, color, ring, true)
	_draw_face(middle, radius, color)
	if not drawn_key().is_empty():
		_draw_text(drawn_key(), size.y - 2.0, KEY_SIZE, Color.WHITE)


## The small text at its foot, or "".
func drawn_key() -> String:
	return "" if touch and not numbered else key


func _ring_color() -> Color:
	if locked or waiting > 0.0:
		return WAITING
	if fills:
		return HeroHealth.GOLD if touch else FULL
	return HeroHealth.BONE if touch else READY


## A lock, the icon or the title.
func _draw_face(middle: Vector2, radius: float, color: Color) -> void:
	if locked:
		var body := Rect2(middle - Vector2(0.3, 0.05) * radius, Vector2(0.6, 0.45) * radius)
		draw_rect(body, WAITING)
		var shackle := middle - Vector2(0, 0.05 * radius)
		draw_arc(shackle, 0.2 * radius, PI, TAU, 16, WAITING, 0.1 * radius, true)
	elif icon != null:
		var side := Vector2.ONE * radius * 1.2
		var tint := DIMMED if waiting > 0.0 else color
		draw_texture_rect(icon, Rect2(middle - side / 2.0, side), false, tint)
	elif touch and sword:
		_draw_sword(middle, radius, color)
	else:
		_draw_text(tr(title), middle.y + FONT_SIZE * 0.35, FONT_SIZE, color)


func _draw_sword(middle: Vector2, radius: float, color: Color) -> void:
	var up := Vector2(1, -1).normalized() * radius
	var across := Vector2(1, 1).normalized() * radius
	draw_line(middle - up * 0.25, middle + up * 0.6, color, radius * 0.12, true)
	draw_line(
		middle - up * 0.25 - across * 0.25, middle - up * 0.25 + across * 0.25, color, 4, true
	)
	draw_line(middle - up * 0.25, middle - up * 0.55, color, 5, true)


func _draw_text(text: String, base: float, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var at := Vector2(0, base)
	# A long word on a small button gets smaller letters, so that the ring does not cut it.
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var fitted := mini(font_size, floori(font_size * (size.x - 4.0 * RING) / wide))
	# Only the small text of a key lies on the ring and needs an edge.
	if font_size == KEY_SIZE:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fitted, 6, BACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fitted, color)
