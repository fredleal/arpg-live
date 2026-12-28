extends GdUnitTestSuite
## The fingers of a phone: the thumb stick, the swipe, the tap, the large button and the skills.

const SCENE := "res://tests/scenes/touch.tscn"

var _scene: Node
var _world: World
var _action: ActionMove


func before_test() -> void:
	var runner := scene_runner(SCENE)
	_scene = runner.scene()
	_world = _scene.get_node("World")
	_action = _scene.get_node("ActionMove")
	_action.set_process(false)
	_world.paused = true
	# The buttons show themselves in their first frame.
	await get_tree().process_frame
	await get_tree().process_frame


func after_test() -> void:
	(_scene.get_node("TouchMoves") as TouchMoves).notification(NOTIFICATION_PAUSED)


func test_a_thumb_dragged_on_the_left_walks_that_way_until_it_lifts() -> void:
	var at := _at(0.2, 0.6)

	_touch(0, at, true)
	_drag(0, at + Vector2(0, 80))
	_action.advance()
	_world.step()

	assert_int(_hero().order).is_equal(SimActor.Order.MOVE)
	var walked := _on_screen(_hero().order_point - _hero().position)
	assert_vector(walked).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.2)

	_touch(0, at + Vector2(0, 80), false)

	var pushed := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	assert_vector(pushed).is_equal(Vector2.ZERO)


func test_a_thumb_back_in_its_place_stands_still() -> void:
	var at := _at(0.2, 0.6)
	_touch(0, at, true)
	_drag(0, at + Vector2(0, 80))

	_drag(0, at + Vector2(3, 0))

	var pushed := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	assert_vector(pushed).is_equal(Vector2.ZERO)


## As a turn of the screen does, through the pointer.
func test_a_released_thumb_walks_no_further() -> void:
	var at := _at(0.2, 0.6)
	_touch(0, at, true)
	_drag(0, at + Vector2(0, 80))

	(_scene.get_node("PointerMove") as PointerMove).release()
	_drag(0, at + Vector2(0, 90))

	var pushed := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	assert_vector(pushed).is_equal(Vector2.ZERO)


func test_a_swipe_on_the_right_rolls_that_way() -> void:
	var at := _at(0.75, 0.4)
	var from := _hero().position

	_touch(1, at, true)
	_drag(1, at + Vector2(-150, 0))
	_touch(1, at + Vector2(-150, 0), false)
	for tick in 12:
		_world.step()

	assert_float(_on_screen(_hero().position - from).x).is_less(0.0)
	assert_object(_hero().dash).is_not_null()


func test_a_tap_on_an_enemy_attacks_it() -> void:
	var enemy := _world.simulation.actor(2)
	var camera: Camera3D = _scene.get_node("IsoCamera")
	var at := camera.unproject_position(Vector3(enemy.position.x, 0.8, enemy.position.y))

	_touch(1, at, true)
	_touch(1, at, false)
	_world.step()

	assert_int(_hero().chosen).is_greater(0)


func test_the_basic_attack_goes_off_by_itself_on_an_enemy_in_reach() -> void:
	var before := _hero().last_attack_tick

	for tick in 90:
		_world.step()

	assert_int(_hero().last_attack_tick).is_greater(before)


func test_the_large_button_held_charges_while_the_other_thumb_walks() -> void:
	var button: SkillButton = _scene.get_node("Attack/Button")
	var at := button.get_global_rect().get_center()
	var thumb := _at(0.2, 0.6)
	_touch(0, thumb, true)
	_drag(0, thumb + Vector2(80, 0))

	_touch(1, at, true)
	_action.advance()
	_world.step()

	assert_int(_hero().held_since).is_greater(0)
	assert_int(_hero().order).is_equal(SimActor.Order.MOVE)

	_touch(1, at, false)
	_world.step()

	assert_int(_hero().held_since).is_equal(0)


## It hits by itself on the way, so the hero must not run to an enemy that is out of reach.
func test_a_tap_on_the_large_button_leaves_the_walk_of_the_other_thumb() -> void:
	var at: Vector2 = _scene.get_node("Attack/Button").get_global_rect().get_center()
	for enemy: SimActor in _world.simulation.targets_of(1):
		enemy.position = _hero().position + Vector2(3.5, 0)
	var thumb := _at(0.2, 0.6)
	_touch(0, thumb, true)
	_drag(0, thumb + Vector2(-80, 0))
	_action.advance()
	_world.step()

	_touch(1, at, true)
	_world.step()
	_touch(1, at, false)
	_action.advance()
	_world.step()

	assert_int(_hero().order).is_equal(SimActor.Order.MOVE)


func test_a_tap_on_a_skill_uses_it_at_once_on_the_nearest_group() -> void:
	var at := _skill(1).get_global_rect().get_center()

	_touch(1, at, true)
	_touch(1, at, false)
	_world.step()

	assert_bool(_hero().ready_at.has("chain")).is_true()


func test_a_dragged_skill_is_aimed_that_way() -> void:
	var at := _skill(1).get_global_rect().get_center()

	_touch(1, at, true)
	_drag(1, at + Vector2(-100, 0))
	_touch(1, at + Vector2(-100, 0), false)

	# Waiting for the next tick.
	var sent: Array[SimCommand] = _world._commands
	assert_int(sent.size()).is_equal(1)
	assert_bool(sent[0].aimed).is_true()
	assert_float(_on_screen(sent[0].point - _hero().position).x).is_less(0.0)


func _skill(slot: int) -> SkillButton:
	return _scene.get_node("Skills/Skill%d" % slot)


func _hero() -> SimActor:
	return _world.simulation.actor(1)


## A place on the screen, by its shares of the width and the height.
func _at(x: float, y: float) -> Vector2:
	return _scene.get_viewport().get_visible_rect().size * Vector2(x, y)


## How a way of the floor looks on the screen.
func _on_screen(way: Vector2) -> Vector2:
	var camera: Camera3D = _scene.get_node("IsoCamera")
	var from := camera.unproject_position(Vector3.ZERO)
	return from.direction_to(camera.unproject_position(Vector3(way.x, 0, way.y)))


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	_scene.get_viewport().push_input(event, true)


func _drag(index: int, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = to
	_scene.get_viewport().push_input(event, true)
