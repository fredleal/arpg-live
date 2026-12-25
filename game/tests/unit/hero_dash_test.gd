extends GdUnitTestSuite
## The dash from the keys, the gamepad and the button on the screen.

const SCENE := "res://tests/scenes/dash.tscn"
const RIGHT_SHOULDER := JOY_BUTTON_RIGHT_SHOULDER

var _runner: GdUnitSceneRunner
var _world: World


func before_test() -> void:
	_runner = scene_runner(SCENE)
	_world = _runner.scene().get_node("World")
	await get_tree().process_frame


func after_test() -> void:
	DeviceInput.stick(Vector2.ZERO)


func test_the_button_dashes_the_way_the_hero_looks_and_shows_the_cooldown() -> void:
	var button: DashButton = _runner.scene().get_node("Dash/Layer/Button")
	var from := _hero().position

	PointerInput.click(_runner.scene().get_viewport(), button.get_global_rect().get_center())
	_world.step()
	await get_tree().process_frame

	assert_bool(_hero().is_dashing(_world.simulation.tick_count)).is_true()
	assert_vector(_hero().position).is_not_equal(from)
	assert_float(button.waiting).is_greater(0.9)


func test_a_second_finger_on_the_button_dashes_once() -> void:
	var button: DashButton = _runner.scene().get_node("Dash/Layer/Button")
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.pressed = true
	touch.position = button.get_global_rect().get_center()

	_runner.scene().get_viewport().push_input(touch, true)
	_world.step()

	assert_bool(_hero().is_dashing(_world.simulation.tick_count)).is_true()
	assert_array(_world.simulation.ignored).is_empty()


func test_a_touch_on_what_covers_the_button_does_not_dash() -> void:
	var button: DashButton = _runner.scene().get_node("Dash/Layer/Button")
	var cover: ColorRect = auto_free(ColorRect.new())
	cover.position = button.position
	cover.size = button.size
	button.get_parent().add_child(cover)
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.pressed = true
	touch.position = button.get_global_rect().get_center()

	_runner.scene().get_viewport().push_input(touch, true)
	_world.step()

	assert_bool(_hero().is_dashing(_world.simulation.tick_count)).is_false()


func test_the_gamepad_button_dashes_the_way_the_stick_points() -> void:
	var from := _hero().position
	_world.paused = false
	DeviceInput.stick(Vector2.LEFT)
	DeviceInput.pad(RIGHT_SHOULDER, true)
	DeviceInput.pad(RIGHT_SHOULDER, false)
	for tick in 12:
		_world.step()

	# Left on the screen is toward negative x and positive z of the floor.
	assert_float(_hero().position.x).is_less(from.x - 1.5)
	assert_float(_hero().position.y).is_greater(from.y + 1.5)


func test_the_key_dashes_toward_the_mouse() -> void:
	var from := _hero().position
	_runner.set_mouse_position(Vector2.ZERO)
	await get_tree().process_frame
	DeviceInput.key(KEY_SHIFT, true)
	DeviceInput.key(KEY_SHIFT, false)
	_world.step()

	# The top left of the screen is toward negative x of the floor.
	assert_float(_hero().position.x).is_less(from.x)


func _hero() -> SimActor:
	return _world.simulation.actor(1)
