extends GdUnitTestSuite
## The bar of the skills in its test scene, and the locks of the first run.

const SCENE := "res://tests/scenes/skills.tscn"
const SAVE := "user://skill_bar_test.json"
## 48 points on the smallest phone, where a point is two units of the game.
const SMALLEST_TARGET := 96.0


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)


func test_the_bar_shows_cooling_ready_and_locked_skills() -> void:
	var runner := scene_runner(SCENE)
	await runner.simulate_frames(2)
	var bar: HeroSkills = runner.scene().get_node("Skills")
	var buttons := bar.get_children()

	assert_float((buttons[0] as SkillButton).waiting).is_greater(0.0)
	assert_float((buttons[1] as SkillButton).waiting).is_equal(0.0)
	assert_bool((buttons[2] as SkillButton).locked).is_false()
	assert_bool((buttons[3] as SkillButton).locked).is_true()
	assert_bool((buttons[3] as SkillButton).fills).is_true()
	for button: SkillButton in buttons:
		assert_object(button.icon).is_not_null()
		assert_float(minf(button.size.x, button.size.y)).is_greater_equal(SMALLEST_TARGET)


func test_the_key_and_the_gamepad_button_of_each_slot_use_its_skill() -> void:
	var runner := scene_runner(SCENE)
	await runner.simulate_frames(2)
	var bar: HeroSkills = runner.scene().get_node("Skills")
	var pad: Array[InputEvent] = [
		_button(JOY_BUTTON_B),
		_trigger(),
		_button(JOY_BUTTON_LEFT_STICK),
		_button(JOY_BUTTON_RIGHT_STICK)
	]

	for slot in range(1, 5):
		var key := InputEventKey.new()
		key.keycode = KEY_0 + slot
		key.pressed = true
		assert_bool(key.is_action_pressed("skill_%d" % slot)).is_true()
		assert_bool(pad[slot - 1].is_action_pressed("skill_%d" % slot)).is_true()

	var second := InputEventKey.new()
	second.keycode = KEY_2
	second.pressed = true
	bar._unhandled_input(second)
	var world: World = runner.scene().get_node("World")
	world.step()

	assert_bool(world.simulation.actor(1).ready_at.has("test_two")).is_true()


func _button(index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = true
	return event


func _trigger() -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_TRIGGER_LEFT
	event.axis_value = 1.0
	return event


func test_the_first_run_opens_two_and_later_ones_all_four() -> void:
	var stats: ActorStats = load("res://features/hero/hero.tres")
	var first := SimActor.new(1, stats, Vector2.ZERO)
	var later := SimActor.new(1, stats, Vector2.ZERO)

	SkillLocks.lock_first_run(SAVE, first)
	SkillLocks.end_run(SAVE)
	SkillLocks.lock_first_run(SAVE, later)

	assert_int(first.open_skills).is_equal(2)
	assert_int(later.open_skills).is_equal(4)


## The title screen pauses the game before the bar has seen its hero.
func test_the_bar_is_hidden_until_it_has_seen_its_hero() -> void:
	var bar: HeroSkills = auto_free(load("res://features/skill/skill_bar.tscn").instantiate())
	add_child(bar)

	assert_bool(bar.visible).is_false()
