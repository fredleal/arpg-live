extends GdUnitTestSuite

const FLOOR := "res://tests/scenes/floor.tscn"
const PAUSED := "res://tests/scenes/archer.tscn"

var _scene: Node
var _world: World


func after_test() -> void:
	DeviceInput.key(KEY_S, false)
	DeviceInput.key(KEY_D, false)


func test_a_key_held_against_a_thin_wall_does_not_walk_around_it() -> void:
	_open(FLOOR)
	var hero := _world.simulation.actor(1)

	# Down on the screen: the hero slides along the wall of row 5, to where the next wall stops it.
	DeviceInput.key(KEY_S, true)
	_run(200)

	assert_vector(hero.position).is_equal_approx(Vector2(8, 5), Vector2.ONE * 0.02)


func test_a_held_key_walks_on_once_the_body_in_the_way_leaves() -> void:
	_open(FLOOR)
	var hero := _world.simulation.actor(1)
	var other := _world.simulation.actor(2)
	hero.position = Vector2(6, 8)
	# Right on the screen, straight ahead.
	other.position = Vector2(6, 8) + Vector2(1, -1).normalized()
	other.prey = 0
	DeviceInput.key(KEY_D, true)
	_run(60)
	var given := (_scene.find_child("HeroOrders") as HeroOrders).given
	_run(60)
	var stopped := hero.position
	assert_int((_scene.find_child("HeroOrders") as HeroOrders).given).is_equal(given)

	other.position = Vector2(2, 2)
	_run(30)

	assert_float(hero.position.distance_to(stopped)).is_greater(1.0)


func test_a_held_key_gives_one_order_while_paused() -> void:
	_open(FLOOR)
	DeviceInput.key(KEY_D, true)
	for frame in 10:
		(_scene.find_child("ActionMove") as ActionMove).advance()

	assert_int((_scene.find_child("HeroOrders") as HeroOrders).given).is_equal(1)


func test_no_key_gives_an_order_after_the_hero_died() -> void:
	_open(FLOOR)
	var orders: HeroOrders = _scene.find_child("HeroOrders")
	DeviceInput.key(KEY_D, true)
	_run(5)
	_world.simulation.actor(1).health.apply_damage(9999)
	_world.simulation.die(_world.simulation.actor(1))
	var given := orders.given

	# Held, then another direction, then an attack, then nothing.
	_run(5)
	DeviceInput.key(KEY_S, true)
	_run(5)
	DeviceInput.pad(JOY_BUTTON_X, true)
	DeviceInput.pad(JOY_BUTTON_X, false)
	DeviceInput.key(KEY_S, false)
	DeviceInput.key(KEY_D, false)
	_run(5)

	assert_int(orders.given).is_equal(given)


func test_a_key_starts_a_scene_that_opens_paused_and_walks() -> void:
	_open(PAUSED)
	var start := _world.simulation.actor(1).position
	assert_bool(_world.paused).is_true()

	DeviceInput.key(KEY_D, true)

	assert_bool(_world.paused).is_false()
	_run(10)
	assert_vector(_world.simulation.actor(1).position).is_not_equal(start)


func _open(path: String) -> void:
	_scene = scene_runner(path).scene()
	_world = _scene.find_child("World")
	_scene.find_child("ActionMove").set_process(false)


func _run(ticks: int) -> void:
	for tick in ticks:
		(_scene.find_child("ActionMove") as ActionMove).advance()
		_world.step()
