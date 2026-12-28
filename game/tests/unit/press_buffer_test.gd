extends GdUnitTestSuite
## A press shortly before an action can start is not lost (`HeroOrders`).

const SCENE := "res://tests/scenes/dash.tscn"

var _world: World
var _orders: HeroOrders


func before_test() -> void:
	var runner := scene_runner(SCENE)
	_world = runner.scene().get_node("World")
	_world.paused = true
	_orders = runner.scene().get_node("HeroOrders")
	await get_tree().process_frame
	_orders.dash(Vector2.RIGHT)
	_world.step()


func test_a_press_150_ms_early_starts_as_soon_as_it_can() -> void:
	_until_ready_in(HeroOrders.EARLY_TICKS)
	var from := _hero().position

	_orders.dash(Vector2.RIGHT)
	_run(HeroOrders.EARLY_TICKS + 4)

	assert_float(_hero().position.distance_to(from)).is_greater(0.0)
	assert_array(_world.simulation.ignored).is_empty()


func test_a_press_much_too_early_is_ignored() -> void:
	_until_ready_in(HeroOrders.EARLY_TICKS * 3)
	var from := _hero().position

	_orders.dash(Vector2.RIGHT)
	_run(HeroOrders.EARLY_TICKS * 4)

	assert_vector(_hero().position).is_equal(from)


func _until_ready_in(ticks: int) -> void:
	_run(_hero().dash.ready - _world.simulation.tick_count - ticks)


## A frame between the ticks, as in the game.
func _run(ticks: int) -> void:
	for tick in ticks:
		_orders._process(0.0)
		_world.step()


func _hero() -> SimActor:
	return _world.simulation.actor(1)
