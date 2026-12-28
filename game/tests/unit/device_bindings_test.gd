extends GdUnitTestSuite
## The bindings of the gamepad and of the mouse and keyboard (issue #343), and the right stick.

const SCENE := "res://tests/scenes/touch.tscn"
## For each action: the key or mouse button, or none, and the gamepad button or trigger.
const BINDINGS := {
	"attack": [null, JOY_BUTTON_X],
	"dash": [KEY_SPACE, JOY_BUTTON_A],
	"drink": [KEY_F, JOY_BUTTON_LEFT_SHOULDER],
	"skill_1": [null, JOY_BUTTON_Y],
	"skill_2": [KEY_Q, JOY_BUTTON_B],
	"skill_3": [KEY_E, JOY_BUTTON_RIGHT_SHOULDER],
	"skill_4": [KEY_R, null],
}


func after_test() -> void:
	_right_stick(0.0)


func test_each_action_has_its_key_and_its_gamepad_button() -> void:
	for action: String in BINDINGS:
		if BINDINGS[action][0] != null:
			var key := InputEventKey.new()
			key.keycode = BINDINGS[action][0]
			key.pressed = true
			assert_bool(key.is_action_pressed(action)).override_failure_message(action).is_true()
		if BINDINGS[action][1] != null:
			var pad := InputEventJoypadButton.new()
			pad.button_index = BINDINGS[action][1]
			pad.pressed = true
			assert_bool(pad.is_action_pressed(action)).override_failure_message(action).is_true()


func test_the_right_stick_aims_a_skill_of_the_gamepad() -> void:
	var runner := scene_runner(SCENE)
	var world: World = runner.scene().get_node("World")
	world.paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	var hero := world.simulation.actor(1)

	_right_stick(-1.0)
	DeviceInput.pad(JOY_BUTTON_B, true)
	DeviceInput.pad(JOY_BUTTON_B, false)

	var sent: Array[SimCommand] = world._commands
	var camera: Camera3D = runner.scene().get_node("IsoCamera")
	var from := camera.unproject_position(Vector3(hero.position.x, 0, hero.position.y))
	var to := camera.unproject_position(Vector3(sent[0].point.x, 0, sent[0].point.y))
	assert_float(to.x).is_less(from.x)


func _right_stick(x: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_RIGHT_X
	event.axis_value = x
	Input.parse_input_event(event)
	Input.flush_buffered_events()
