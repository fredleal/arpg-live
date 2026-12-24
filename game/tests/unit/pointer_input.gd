class_name PointerInput
## Sends the clicks and taps of tests. Godot turns a tap into the left mouse button.


static func button(at: Vector2, pressed: bool, index := MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.position = at
	event.pressed = pressed
	return event


## Presses and releases at a point of the viewport.
static func click(viewport: Viewport, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		viewport.push_input(button(at, pressed), true)
