extends GdUnitTestSuite
## Which enemies the attack key chooses: those the hero sees, on the screen or close.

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
	DeviceInput.key(KEY_SPACE, false)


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


func _view(meters: Vector2) -> void:
	var camera: IsoCamera = _scene.get_node("IsoCamera")
	camera.min_view = meters
	camera.update_size()


func _attack() -> void:
	DeviceInput.key(KEY_SPACE, true)


func _enemy() -> SimActor:
	return _world.simulation.actor(2)


func _orders() -> HeroOrders:
	return _scene.get_node("HeroOrders")
