extends GdUnitTestSuite

## The companion prototype (`?scene=companion`): the start of a run and the way through its screens.

const SCENE := "res://tests/scenes/companion.tscn"
const FAIRY: CompanionStats = preload("res://features/companion/fairy.tres")


func _set_up(element: ElementState.Element) -> Simulation:
	var simulation := Simulation.new(1, Trial.bounds())
	Trial.set_up(simulation, FAIRY, element)
	return simulation


func test_the_element_is_that_of_the_blow_of_the_hero_only() -> void:
	var simulation := _set_up(ElementState.Element.FIRE)

	var stats := simulation.actor(1).stats
	assert_int(stats.blow.element).is_equal(ElementState.Element.FIRE)
	assert_int(Trial.HERO.blow.element).is_equal(ElementState.Element.NONE)
	assert_object(simulation.companion.stats).is_same(FAIRY)


func test_the_waves_grow_and_end_with_a_boss() -> void:
	var simulation := _set_up(ElementState.Element.WATER)

	var waves := simulation.waves.arenas[0].plan.waves
	assert_bool(simulation.waves.wins).is_true()
	assert_int(waves[1].enemies.size()).is_greater(waves[0].enemies.size())
	assert_object(waves[-1].enemies[0].volley).is_not_null()
	assert_object(waves[0].enemies[0].drops).is_null()


func test_a_run_is_offered_power_ups_after_waves_and_not_by_the_clock() -> void:
	var deck := _set_up(ElementState.Element.WATER).power_ups.deck

	assert_bool(deck.after_waves).is_true()
	assert_array(deck.offer_ticks).is_empty()


func test_three_taps_begin_a_run_and_its_end_leads_back_to_the_choice() -> void:
	var runner := scene_runner(SCENE)
	var game := runner.scene()

	(game.find_child("Sword", true, false) as Button).pressed.emit()
	await runner.simulate_frames(1)
	(game.find_child("Robot", true, false) as Button).pressed.emit()
	(game.find_child("Lightning", true, false) as Button).pressed.emit()
	await runner.simulate_frames(3)
	var run: TrialRun = game.get_child(game.get_child_count() - 1)
	var world: World = run.get_node("World")
	assert_int(world.simulation.tick_count).is_greater(0)
	assert_bool((game.get_node("Layer/Shade") as Control).visible).is_false()

	world.simulation.actor(1).health.apply_damage(Trial.HERO_HEALTH)
	await runner.simulate_frames(3)
	assert_object(game.find_child("Again", true, false)).is_null()
	await await_millis(800)
	var again: Button = game.find_child("Again", true, false)
	assert_bool(again.has_focus()).is_true()
	again.pressed.emit()
	await runner.simulate_frames(3)

	assert_object(game.find_child("Sword", true, false)).is_not_null()
	assert_bool(is_instance_valid(run)).is_false()
