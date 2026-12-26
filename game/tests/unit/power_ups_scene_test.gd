extends GdUnitTestSuite

## The choice of a power-up in its test scene: three buttons, and the run goes on after one.

const SCENE := "res://tests/scenes/power_ups.tscn"


func test_the_run_waits_for_a_choice_and_goes_on_after_it() -> void:
	var runner := scene_runner(SCENE)
	var world: World = runner.scene().get_node("World")
	var rows: MenuRows = runner.scene().get_node("PowerUpChoice/Shade/Center/Rows")
	await runner.simulate_frames(3)
	assert_int(world.simulation.tick_count).is_equal(151)
	assert_int(rows.find_children("*", "Button", false, false).size()).is_equal(3)
	var first: Button = rows.get_child(1)
	assert_bool(first.has_focus()).is_true()

	# A player who is pressing attack must not take a card before reading it.
	assert_bool(first.disabled).is_true()
	await runner.simulate_frames(60, 17)
	assert_bool(first.disabled).is_false()

	first.pressed.emit()
	await runner.simulate_frames(3)

	assert_array(world.simulation.power_ups.taken).has_size(1)
	assert_int(world.simulation.tick_count).is_greater(151)
	assert_bool(runner.scene().get_node("PowerUpChoice/Shade").visible).is_false()
