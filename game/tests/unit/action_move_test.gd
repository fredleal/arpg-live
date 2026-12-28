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
	DeviceInput.pad(JOY_BUTTON_X, false)
	DeviceInput.stick(Vector2.ZERO)
	for button: JoyButton in [
		JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT
	]:
		DeviceInput.pad(button, false)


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


# gdUnit4 reads the cases from `test_parameters`, which the body does not use.
@warning_ignore("unused_parameter")
# gdlint: disable=unused-argument
func test_the_pad_walks_as_the_stick_does(
	buttons: Array,
	way: Vector2,
	test_parameters := [
		[[JOY_BUTTON_DPAD_UP], Vector2.UP],
		[[JOY_BUTTON_DPAD_DOWN], Vector2.DOWN],
		[[JOY_BUTTON_DPAD_LEFT], Vector2.LEFT],
		[[JOY_BUTTON_DPAD_RIGHT], Vector2.RIGHT],
		[[JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT], Vector2(-1, -1)],
		[[JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT], Vector2(1, -1)],
		[[JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT], Vector2(-1, 1)],
		[[JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT], Vector2(1, 1)]
	]
) -> void:
	var start := _hero().position
	DeviceInput.stick(way.normalized())
	var with_stick := _walked_on_screen(10)
	DeviceInput.stick(Vector2.ZERO)
	_run(2)
	_hero().position = start
	for button: JoyButton in buttons:
		DeviceInput.pad(button, true)

	assert_vector(_walked_on_screen(10)).is_equal_approx(with_stick, CLOSE)
	assert_vector(with_stick.normalized()).is_equal_approx(way.normalized(), CLOSE)


# gdlint: enable=unused-argument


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


func test_a_held_key_does_not_cancel_an_attack_or_a_click() -> void:
	DeviceInput.key(KEY_S, true)
	_run(5)
	DeviceInput.pad(JOY_BUTTON_X, true)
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
	DeviceInput.pad(JOY_BUTTON_X, true)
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


func _hero() -> SimActor:
	return _orders().hero()


func _move() -> ActionMove:
	return _scene.get_node("ActionMove")


func _orders() -> HeroOrders:
	return _scene.get_node("HeroOrders")
