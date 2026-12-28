extends GdUnitTestSuite
## Swapping an item: a tap or click on it, and the gamepad button for one in reach.

const SCENE := "res://tests/scenes/loot.tscn"
const HERO_ID := 1

var _scene: Node3D
var _world: World


func before_test() -> void:
	_scene = auto_free(load(SCENE).instantiate())
	add_child(_scene)
	_world = _scene.get_node("World")
	_world.paused = true
	await get_tree().process_frame


func after_test() -> void:
	DeviceInput.pad(JOY_BUTTON_X, false)


func _hero() -> SimActor:
	return _world.simulation.actor(HERO_ID)


func _sword() -> FloorItem:
	return _world.simulation.floor_items[0]


func _tap(found: FloorItem) -> void:
	var camera: Camera3D = _scene.get_node("IsoCamera")
	var at := camera.unproject_position(Vector3(found.position.x, 0.1, found.position.y))
	var pointer: PointerMove = _scene.get_node("PointerMove")
	for pressed: bool in [true, false]:
		pointer.handle(PointerInput.button(at, pressed))


func _run(ticks: int) -> void:
	for tick in ticks:
		_world.step()


func _titles() -> Array:
	return _hero().worn_items().map(func(item: Item) -> String: return item.title)


func test_a_tap_on_an_item_far_away_walks_there_and_swaps() -> void:
	_tap(_sword())
	_run(1)

	assert_int(_hero().order).is_equal(SimActor.Order.TAKE)
	_run(120)
	assert_array(_titles()).contains(["Rusty sword"])


func test_the_attack_button_of_the_gamepad_swaps_an_item_with_no_enemy_near() -> void:
	_hero().position = _sword().position
	DeviceInput.pad(JOY_BUTTON_X, true)
	_run(1)
	assert_array(_titles()).contains(["Rusty sword"])


func test_the_button_takes_nothing_out_of_reach() -> void:
	DeviceInput.pad(JOY_BUTTON_X, true)
	_run(1)

	assert_int(_hero().order).is_not_equal(SimActor.Order.TAKE)


## A bow reaches an enemy that is too far for a sword, so the button shoots at it.
func test_the_button_attacks_whoever_the_weapon_reaches() -> void:
	for each: Array in [["weapons/sword", 1], ["classes/weapons/bow", 0]]:
		await before_test()
		_hero().position = _sword().position
		_hero().attack = (load("res://features/%s.tres" % each[0]) as Weapon).attack
		_add_enemy(6.0)

		DeviceInput.pad(JOY_BUTTON_X, true)
		_run(1)

		assert_int(_titles().count("Rusty sword")).is_equal(each[1])
		DeviceInput.pad(JOY_BUTTON_X, false)
		_scene.free()


## So many meters from the hero, toward the middle of the room.
func _add_enemy(meters: float) -> void:
	var way := _hero().position.direction_to(_world.simulation.bounds.get_center())
	var at := _hero().position + (Vector2.RIGHT if way == Vector2.ZERO else way) * meters
	_world.simulation.add_actor(load("res://features/enemy/enemy.tres"), at)
