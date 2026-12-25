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
