extends GdUnitTestSuite
## The large button while the other thumb walks away from every enemy.

const SCENE := "res://tests/scenes/touch.tscn"

var _scene: Node
var _world: World
var _action: ActionMove
## The middle of the large button.
var _attack: Vector2


func before_test() -> void:
	_scene = scene_runner(SCENE).scene()
	_world = _scene.get_node("World")
	_action = _scene.get_node("ActionMove")
	_action.set_process(false)
	_world.paused = true
	# The buttons show themselves in their first frame.
	await get_tree().process_frame
	await get_tree().process_frame
	_attack = _scene.get_node("Attack/Button").get_global_rect().get_center()


func after_test() -> void:
	(_scene.get_node("TouchMoves") as TouchMoves).notification(NOTIFICATION_PAUSED)


## It hits by itself on the way, so the hero must not run to an enemy that is out of reach.
func test_a_tap_leaves_the_walk_of_the_other_thumb() -> void:
	_walk_away_from_enemies_at(3.5)
	_action.advance()
	_world.step()

	ScreenFingers.touch(_scene, 1, _attack, true)
	_world.step()
	ScreenFingers.touch(_scene, 1, _attack, false)
	_action.advance()
	_world.step()

	assert_int(_hero().order).is_equal(SimActor.Order.MOVE)


## Who backs away from the enemies still wants to hit them.
func test_a_charge_goes_at_the_nearest_group_when_nobody_is_on_the_way() -> void:
	_walk_away_from_enemies_at(1.5)

	ScreenFingers.touch(_scene, 1, _attack, true)
	_world.step()
	ScreenFingers.touch(_scene, 1, _attack, false)

	var sent := _world._commands.filter(
		func(each: SimCommand) -> bool: return each.skill == "heavy"
	)
	assert_int(sent.size()).is_equal(1)
	assert_float(sent[0].point.x).is_greater(0.9)


func _walk_away_from_enemies_at(meters: float) -> void:
	for enemy: SimActor in _world.simulation.targets_of(1):
		enemy.position = _hero().position + Vector2(meters, 0)
	var thumb := _scene.get_viewport().get_visible_rect().size * Vector2(0.2, 0.6)
	ScreenFingers.touch(_scene, 0, thumb, true)
	ScreenFingers.drag(_scene, 0, thumb + Vector2(-80, 0))
	assert_float(_action.heading().x).is_less(0.0)


func _hero() -> SimActor:
	return _world.simulation.actor(1)
