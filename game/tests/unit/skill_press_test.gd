extends GdUnitTestSuite
## When a button of the bar uses its skill: one that takes no aim as the finger goes down, one that
## takes an aim as it lifts, so that it can be dragged first.

const SCENE := preload("res://tests/scenes/skills.tscn")
const CHAIN := 1
const PARRY := 3

var _world: World
var _bar: HeroSkills


func before_test() -> void:
	var scene: Node = auto_free(SCENE.instantiate())
	add_child(scene)
	_world = scene.get_node("World")
	_bar = scene.get_node("Skills")
	# The scene has just used the chain, and an early press would be kept for later.
	_world.simulation.actors()[0].ready_at.clear()


func test_a_skill_that_takes_no_aim_goes_off_as_the_finger_goes_down() -> void:
	_button(PARRY).pressed.emit()

	assert_array(_used()).contains_exactly([PARRY])
	_button(PARRY).let_go.emit(Vector2.ZERO)
	assert_array(_used()).contains_exactly([PARRY])


func test_a_skill_that_takes_an_aim_waits_for_the_finger_to_lift() -> void:
	_button(CHAIN).pressed.emit()

	assert_array(_used()).is_empty()
	_button(CHAIN).let_go.emit(Vector2.ZERO)
	assert_array(_used()).contains_exactly([CHAIN])


func _button(slot: int) -> SkillButton:
	return _bar.get_child(slot - 1)


## The slots that were asked for and not yet obeyed.
func _used() -> Array:
	return _world._commands.map(func(each: SimCommand) -> int: return each.target)
