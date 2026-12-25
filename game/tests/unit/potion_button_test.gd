extends GdUnitTestSuite
## The potion button answers one press of a finger or of the mouse with one potion.

const SCENE := "res://tests/scenes/potion.tscn"

var _runner: GdUnitSceneRunner
var _world: World
var _button: Button


func before_test() -> void:
	_runner = scene_runner(SCENE)
	_world = _runner.scene().get_node("World")
	_button = _runner.scene().get_node("PotionButton/Drink")
	await get_tree().process_frame


func test_a_second_finger_drinks_once_and_does_not_walk() -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.pressed = true
	touch.position = _button.get_global_rect().get_center()

	_runner.scene().get_viewport().push_input(touch, true)
	_world.step()

	assert_int(_hero().potions).is_equal(1)
	assert_int(_hero().order).is_equal(SimActor.Order.NONE)


func test_a_click_of_the_mouse_drinks_once() -> void:
	PointerInput.click(_runner.scene().get_viewport(), _button.get_global_rect().get_center())
	_world.step()

	assert_int(_hero().potions).is_equal(1)


func test_the_first_finger_drinks_once_with_its_emulated_click() -> void:
	var at := _button.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = pressed
		touch.position = at
		_runner.scene().get_viewport().push_input(touch, true)
		var click := InputEventMouseButton.new()
		click.device = InputEvent.DEVICE_ID_EMULATION
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		_runner.scene().get_viewport().push_input(click, true)
	_world.step()

	assert_int(_hero().potions).is_equal(1)


func _hero() -> SimActor:
	return _world.simulation.actor(1)
