class_name SlotFace
## Draws a skill button as a slot of the bar: its icon, how long it is not ready, its lock, and
## under it the letter of the key or gamepad button.

const BONE := Color(0.92, 0.87, 0.74)
const GOLD := Color(0.66, 0.53, 0.27)
const DIM := Color(0.92, 0.87, 0.74, 0.3)
const GROUND := Color(0.07, 0.06, 0.05, 0.85)


static func draw(button: SkillButton) -> void:
	var box := Rect2(Vector2.ZERO, button.size)
	button.draw_rect(box, GROUND)
	var ready := not button.locked and button.waiting <= 0.0
	_face(button, BONE if ready else DIM)
	if not button.locked and button.waiting > 0.0:
		var covered := Vector2(box.size.x, box.size.y * button.waiting)
		button.draw_rect(Rect2(Vector2.ZERO, covered), Color(0, 0, 0, 0.55))
		_text(button, str(button.left), box.size.y / 2 + 7, 20, BONE)
	button.draw_rect(box, GOLD if ready else DIM, false, 1.0)
	_text(button, button.key, box.size.y + 15, 13, BONE)


static func _face(button: SkillButton, color: Color) -> void:
	var middle := button.size / 2
	if button.locked:
		var body := Rect2(middle - Vector2(7, 1), Vector2(14, 11))
		button.draw_rect(body, color)
		button.draw_arc(middle - Vector2(0, 1), 5, PI, TAU, 12, color, 2.0, true)
	elif button.icon != null:
		var side := button.size * 0.7
		button.draw_texture_rect(button.icon, Rect2(middle - side / 2, side), false, color)
	else:
		_text(button, button.tr(button.title), middle.y + 4, 11, color)


static func _text(
	button: SkillButton, text: String, base: float, of_size: int, color: Color
) -> void:
	var font := button.get_theme_default_font()
	var at := Vector2(-10, base)
	var wide := button.size.x + 20
	button.draw_string_outline(
		font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, of_size, 4, GROUND
	)
	button.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, of_size, color)
