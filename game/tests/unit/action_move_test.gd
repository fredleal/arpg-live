extends GdUnitTestSuite

const SCENE := "res://features/prototype/prototype.tscn"
const CLOSE := Vector2.ONE * 0.02

var _scene: Node
var _world: World
var _camera: IsoCamera


func before_test() -> void:
	var runner := scene_runner(SCENE)
	_scene = runner.scene()
	_world = _scene.get_node("World")
	_camera = _scene.get_node("IsoCamera")
	# Only the test advances the run, so that every check sees whole steps.
	_world.paused = true
	_move().set_process(false)
	await get_tree().process_frame


func after_test() -> void:
	for keycode: Key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		DeviceInput.key(keycode, false)
	DeviceInput.key(KEY_SPACE, false)
	DeviceInput.stick(Vector2.ZERO)


func test_every_direction_key_walks_that_way_on_the_screen() -> void:
	var keys: Dictionary[Key, Vector2] = {
		KEY_W: Vector2.UP,
		KEY_UP: Vector2.UP,
		KEY_S: Vector2.DOWN,
		KEY_DOWN: Vector2.DOWN,
		KEY_A: Vector2.LEFT,
		KEY_LEFT: Vector2.LEFT,
		KEY_D: Vector2.RIGHT,
		KEY_RIGHT: Vector2.RIGHT,
	}
	for keycode: Key in keys:
		DeviceInput.key(keycode, true)
		var walked := _walked_on_screen(10)
		DeviceInput.key(keycode, false)
		_run(2)

		assert_vector(walked.normalized()).is_equal_approx(keys[keycode], CLOSE)


func test_the_stick_walks_the_way_it_points_on_the_screen() -> void:
	var direction := Vector2(1, -1).normalized()
	DeviceInput.stick(direction)

	assert_vector(_walked_on_screen(10).normalized()).is_equal_approx(direction, CLOSE)


func test_a_stick_inside_the_dead_zone_orders_nothing() -> void:
	DeviceInput.stick(Vector2(0.1, 0.1))
	_run(5)

	assert_int(_orders().given).is_equal(0)


func test_a_held_key_keeps_walking_and_releasing_it_stops() -> void:
	var start := _hero().position
	DeviceInput.key(KEY_S, true)
	_run(60)
	DeviceInput.key(KEY_S, false)
	_run(2)
	var end := _hero().position
	_run(20)

	assert_float(start.distance_to(end)).is_greater(3.0)
	assert_vector(_hero().position).is_equal(end)


func test_a_held_key_slides_along_a_wall_to_its_corner() -> void:
	var room := _world.simulation.bounds
	var corner := room.position
	_world.simulation.actor(2).health.apply_damage(999)
	_hero().position = Vector2(corner.x + 1.0, room.get_center().y)

	# Up on the screen is towards the corner with the lowest x and y.
	DeviceInput.key(KEY_W, true)
	_run(300)

	assert_float(_hero().position.distance_to(corner)).is_less(ActionMove.REFILL)


func test_attack_takes_the_closest_enemy_in_front() -> void:
	var near_behind := _actor_at(Vector2(0, 2), 1.0)
	var far_ahead := _actor_at(Vector2(0, -1), 4.0)
	var near_ahead := _actor_at(Vector2(0, -1), 3.0)
	_face(Vector2(0, -1))

	DeviceInput.pad(JOY_BUTTON_A, true)
	DeviceInput.pad(JOY_BUTTON_A, false)
	_run(1)

	assert_int(_hero().order_target).is_equal(near_ahead)
	assert_int(near_behind).is_not_equal(far_ahead)


func test_attack_takes_the_closest_enemy_when_none_is_in_front() -> void:
	var near := _actor_at(Vector2(0, 1), 1.0)
	_world.simulation.actor(2).health.apply_damage(999)
	_actor_at(Vector2(0, 1), 3.0)
	_face(Vector2(0, -1))

	DeviceInput.key(KEY_SPACE, true)
	_run(1)

	assert_int(_hero().order).is_equal(SimActor.Order.ATTACK)
	assert_int(_hero().order_target).is_equal(near)


func test_a_held_key_does_not_cancel_an_attack_or_a_click() -> void:
	DeviceInput.key(KEY_S, true)
	_run(5)
	DeviceInput.key(KEY_SPACE, true)
	_run(5)
	assert_int(_hero().order).is_equal(SimActor.Order.ATTACK)

	_orders().move_to(_hero().position + Vector2(-3, 0))
	_run(60)
	DeviceInput.key(KEY_S, false)
	_run(1)

	assert_int(_hero().order).is_equal(SimActor.Order.NONE)


func test_a_new_direction_takes_over_from_a_click() -> void:
	_orders().move_to(_hero().position + Vector2(-3, 0))
	DeviceInput.key(KEY_D, true)

	assert_vector(_walked_on_screen(10).normalized()).is_equal_approx(Vector2.RIGHT, CLOSE)


func test_a_fight_played_with_keys_and_a_stick_replays_to_the_same_hash() -> void:
	_world.paused = false
	_scene.call("_start_fight")
	_world.paused = true
	_world.record()
	DeviceInput.stick(Vector2.RIGHT)
	_run(30)
	DeviceInput.stick(Vector2.ZERO)
	DeviceInput.key(KEY_W, true)
	_run(10)
	DeviceInput.key(KEY_W, false)
	DeviceInput.key(KEY_SPACE, true)
	_run(300)

	var check := DataCheck.new()
	var replayed := Recording.replay(_world.recording(), check)

	assert_array(check.errors).is_empty()
	assert_int(Outcome.of(replayed, 1)).is_equal(Outcome.Result.WON)
	assert_str(StateHash.of(replayed)).is_equal(StateHash.of(_world.simulation))


## One turn of the input and then one tick, as many times as asked.
func _run(ticks: int) -> void:
	for tick in ticks:
		_move().advance()
		_world.step()
		(_scene.get_node("Hero") as Hero).refresh()


func _walked_on_screen(ticks: int) -> Vector2:
	var start := _screen(_hero().position)
	_run(ticks)
	return _screen(_hero().position) - start


func _screen(point: Vector2) -> Vector2:
	return _camera.unproject_position(Vector3(point.x, 0, point.y))


func _actor_at(direction: Vector2, distance: float) -> int:
	var at := _hero().position + direction * distance
	return _world.simulation.add_actor(load("res://features/enemy/enemy.tres"), at)


func _face(direction: Vector2) -> void:
	var hero: Hero = _scene.get_node("Hero")
	hero.basis = Basis.looking_at(Vector3(direction.x, 0, direction.y))


func _hero() -> SimActor:
	return _orders().hero()


func _move() -> ActionMove:
	return _scene.get_node("ActionMove")


func _orders() -> HeroOrders:
	return _scene.get_node("HeroOrders")
