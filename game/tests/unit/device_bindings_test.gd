extends GdUnitTestSuite
## The bindings of the gamepad and of the mouse and keyboard (issue #343), and the right stick.

const SCENE := "res://tests/scenes/touch.tscn"
const GAME := "res://features/dungeon/dungeon_game.tscn"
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


## The keys and gamepad buttons that some test scenes use for two things. In the game a press asks
## for one.
func test_one_press_is_one_command_in_the_published_game() -> void:
	var game: Node = auto_free(load(GAME).instantiate())
	game.save_path = create_temp_dir("bindings").path_join("player.json")
	game.shows_title = false
	var runner := scene_runner(game)
	await runner.simulate_frames(2)
	(game.get_node("Town") as Town).entered.emit()
	await runner.simulate_frames(2)
	var world: World = runner.find_child("World")
	world.paused = true
	var hero := world.simulation.actor(1)
	hero.open_skills = hero.stats.skills.size()
	hero.filled = 100

	for press: Callable in _presses():
		world._commands.clear()
		press.call(true)
		press.call(false)
		assert_int(world._commands.size()).override_failure_message(str(press)).is_equal(1)


func _presses() -> Array[Callable]:
	var found: Array[Callable] = [_right_trigger]
	for key: Key in [KEY_F, KEY_Q, KEY_E, KEY_R]:
		found.append(func(pressed: bool) -> void: DeviceInput.key(key, pressed))
	for button: JoyButton in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_B]:
		found.append(func(pressed: bool) -> void: DeviceInput.pad(button, pressed))
	return found


func _right_trigger(pressed: bool) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_TRIGGER_RIGHT
	event.axis_value = float(pressed)
	Input.parse_input_event(event)
	Input.flush_buffered_events()
