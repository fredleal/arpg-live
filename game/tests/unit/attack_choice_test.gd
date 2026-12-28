extends GdUnitTestSuite
## Which enemies the attack button chooses: those the hero sees, on the screen or close.

const SCENE := "res://features/prototype/prototype.tscn"

var _scene: Node
var _world: World


func before_test() -> void:
	_scene = scene_runner(SCENE).scene()
	_world = _scene.get_node("World")
	_world.paused = true
	_scene.get_node("ActionMove").set_process(false)
	await get_tree().process_frame


func after_test() -> void:
	DeviceInput.pad(JOY_BUTTON_X, false)


func test_attack_takes_the_closest_enemy_in_front() -> void:
	_face(Vector2(0, -1))
	var near_behind := _actor_at(Vector2(0, 1), 1.0)
	var far_ahead := _actor_at(Vector2(0, -1), 4.0)
	var near_ahead := _actor_at(Vector2(0, -1), 3.0)

	DeviceInput.pad(JOY_BUTTON_X, true)
	DeviceInput.pad(JOY_BUTTON_X, false)
	_run(1)

	assert_int(_hero().order_target).is_equal(near_ahead)
	assert_int(near_behind).is_not_equal(far_ahead)


func test_attack_takes_the_closest_enemy_when_none_is_in_front() -> void:
	_face(Vector2(0, -1))
	var near := _actor_at(Vector2(0, 1), 1.0)
	_world.simulation.actor(2).health.apply_damage(999)
	_actor_at(Vector2(0, 1), 3.0)

	DeviceInput.pad(JOY_BUTTON_X, true)
	_run(1)

	assert_int(_hero().order).is_equal(SimActor.Order.ATTACK)
	assert_int(_hero().order_target).is_equal(near)


## The body can look elsewhere than the way the hero last walked, as after it strikes.
func test_attack_looks_for_the_enemy_where_the_hero_looks_now() -> void:
	_face(Vector2(0, -1))
	var struck := _actor_at(Vector2(0, 1), 1.0)
	_orders().attack(struck)
	_run(1)
	_orders().move_to(_hero().position)
	_world.simulation.actor(struck).health.apply_damage(999)
	_actor_at(Vector2(0, -1), 1.0)
	var seen_ahead := _actor_at(Vector2(0, 1), 3.0)

	DeviceInput.pad(JOY_BUTTON_X, true)
	_run(1)

	assert_int(_hero().order_target).is_equal(seen_ahead)


func test_an_enemy_behind_a_wall_is_not_chosen() -> void:
	var rows := PackedStringArray()
	for y in 24:
		rows.append(("#" if y == 12 else ".").repeat(24))
	_orders().hero().position = Vector2(0, 2)
	_enemy().position = Vector2(0, -2)
	_world.simulation.floor_map = FloorMap.new(Vector2i(-12, -12), rows)

	_attack()

	assert_int(_orders().given).is_equal(0)


func test_an_enemy_far_and_off_the_screen_is_not_chosen() -> void:
	_view(Vector2(2, 2))
	_enemy().position = _orders().hero().position + Vector2(10, -10)

	_attack()

	assert_int(_orders().given).is_equal(0)


func test_an_enemy_off_the_screen_but_close_is_chosen() -> void:
	_view(Vector2(2, 2))
	_enemy().position = _orders().hero().position + Vector2(5, 0)

	_attack()

	assert_int(_orders().given).is_equal(1)


func test_an_enemy_far_but_on_the_screen_is_chosen() -> void:
	_view(Vector2(60, 40))
	_enemy().position = _orders().hero().position + Vector2(10, -10)

	_attack()

	assert_int(_orders().given).is_equal(1)


func _actor_at(direction: Vector2, distance: float) -> int:
	var at := _hero().position + direction * distance
	return _world.simulation.add_actor(load("res://features/enemy/enemy.tres"), at)


## A short walk that way, long enough for the body to turn.
func _face(direction: Vector2) -> void:
	_orders().move_to(_hero().position + direction)
	_run(30)


## One turn of the input and then one tick, as many times as asked.
func _run(ticks: int) -> void:
	for tick in ticks:
		_scene.get_node("ActionMove").advance()
		_world.step()
		(_scene.get_node("Hero") as Hero).refresh()


func _hero() -> SimActor:
	return _orders().hero()


func _view(meters: Vector2) -> void:
	var camera: IsoCamera = _scene.get_node("IsoCamera")
	camera.min_view = meters
	camera.update_size()


func _attack() -> void:
	DeviceInput.pad(JOY_BUTTON_X, true)


func _enemy() -> SimActor:
	return _world.simulation.actor(2)


func _orders() -> HeroOrders:
	return _scene.get_node("HeroOrders")
