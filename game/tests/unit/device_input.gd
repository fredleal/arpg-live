class_name DeviceInput
## Presses keys, gamepad buttons, the left stick, a finger and the mouse in tests, through the input
## map of the project.


static func key(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = pressed
	_send(event)


static func pad(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	_send(event)


## Holds the left stick there. `Vector2.ZERO` lets it go. Down is positive y, as on the screen.
static func stick(at: Vector2) -> void:
	for axis: int in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var event := InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = at[axis]
		_send(event)


## A finger at `at`, in the pixels of the window, such as `middle_of` a control.
static func touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = pressed
	_send(event)


## The left mouse button at `at`, in the pixels of the window.
static func click(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = pressed
	_send(event)


## In the pixels of the window, where the events of a device are.
static func middle_of(control: Control) -> Vector2:
	var middle := control.get_global_transform_with_canvas() * (control.size / 2)
	return control.get_viewport().get_final_transform() * middle


static func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
