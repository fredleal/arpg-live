extends GdUnitTestSuite

## The cards of a power-up take no choice at first, by keys, gamepad, touch or mouse.

const SCENE := "res://tests/scenes/power_ups.tscn"

var _world: World
var _choice: PowerUpChoice
var _card: Button
var _offer: Array[int] = []
## Where the first card is, also while the cards are hidden.
var _at: Vector2


func before_test() -> void:
	var scene := scene_runner(SCENE).scene()
	_world = scene.get_node("World")
	_choice = scene.get_node("PowerUpChoice")
	_choice.set_process(false)
	await get_tree().process_frame
	_offer = _world.simulation.power_ups.offered.duplicate()
	_appear_again()


func after_test() -> void:
	DeviceInput.key(KEY_SPACE, false)
	DeviceInput.pad(JOY_BUTTON_A, false)
	_touch(false)


func test_an_early_press_is_refused_and_a_later_one_chooses() -> void:
	for press: Callable in [_key, _pad, _touch, _mouse]:
		_appear_again()
		_choice.advance(DeafTime.SECONDS * 0.9)

		press.call(true)
		press.call(false)
		await _ticks()
		assert_array(_world.simulation.power_ups.taken).is_empty()
		assert_float(_card.modulate.a).is_less(1.0)

		_choice.advance(DeafTime.SECONDS * 0.1)
		assert_float(_card.modulate.a).is_equal(1.0)
		press.call(true)
		press.call(false)
		await _ticks()
		assert_array(_world.simulation.power_ups.taken).has_size(1)
		_world.simulation.power_ups.taken.clear()


func test_a_press_that_starts_early_is_refused_however_long_it_is_held() -> void:
	for press: Callable in [_key, _pad, _touch, _mouse]:
		_appear_again()
		press.call(true)
		_choice.advance(DeafTime.SECONDS * 10)
		press.call(false)
		await _ticks()
		assert_array(_world.simulation.power_ups.taken).is_empty()


func test_what_was_down_before_the_cards_appeared_chooses_nothing() -> void:
	for press: Callable in [_key, _pad, _touch, _mouse]:
		_hide()
		press.call(true)
		_appear_again()
		_choice.advance(DeafTime.SECONDS * 10)
		press.call(false)
		await _ticks()
		assert_array(_world.simulation.power_ups.taken).is_empty()


## Shows the same offer as if it were new.
func _appear_again() -> void:
	_hide()
	_world.simulation.power_ups.offered.assign(_offer)
	_choice.refresh()
	_card = _choice.get_node("Shade/Center/Rows").get_child(1)
	# The container places the new buttons now, and not one frame later.
	_card.get_parent().notification(Container.NOTIFICATION_SORT_CHILDREN)
	_at = DeviceInput.middle_of(_card)


func _hide() -> void:
	_world.simulation.power_ups.offered.clear()
	_choice.refresh()


## A chosen card reaches the simulation in the next ticks.
func _ticks() -> void:
	for tick in 3:
		await get_tree().physics_frame


func _key(pressed: bool) -> void:
	DeviceInput.key(KEY_SPACE, pressed)


func _pad(pressed: bool) -> void:
	DeviceInput.pad(JOY_BUTTON_A, pressed)


func _touch(pressed: bool) -> void:
	DeviceInput.touch(_at, pressed)


func _mouse(pressed: bool) -> void:
	DeviceInput.click(_at, pressed)
