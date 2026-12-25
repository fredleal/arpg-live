extends GdUnitTestSuite
## A click or a tap once the run is over for the hero: it died, or it won.

const SCENE := "res://features/prototype/prototype.tscn"
const AT := Vector2(40, 200)

var _scene: Node
var _world: World


func before_test() -> void:
	_scene = scene_runner(SCENE).scene()
	_world = _scene.get_node("World")
	_world.paused = true
	await get_tree().process_frame


func test_a_click_before_the_end_sends_an_order() -> void:
	_press()

	assert_int(_orders().given).is_equal(1)


func test_a_click_after_the_hero_died_sends_no_order() -> void:
	_orders().hero().health.apply_damage(9999)

	_press()

	assert_int(_orders().given).is_equal(0)


func test_a_click_while_the_game_waits_after_a_win_sends_no_order() -> void:
	_world.simulation.actor(2).health.apply_damage(9999)
	_world.step()

	_press()

	assert_int(_orders().given).is_equal(0)


func test_a_press_held_into_the_end_stops_sending() -> void:
	_press()
	_orders().hero().health.apply_damage(9999)
	(_scene.get_node("IsoCamera") as Camera3D).position += Vector3(1, 0, 0)

	(_scene.get_node("PointerMove") as PointerMove).advance(1.0)

	assert_int(_orders().given).is_equal(1)


func _press() -> void:
	var pointer: PointerMove = _scene.get_node("PointerMove")
	pointer.handle(PointerInput.button(AT, true))


func _orders() -> HeroOrders:
	return _scene.get_node("HeroOrders")
