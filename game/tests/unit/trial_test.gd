extends GdUnitTestSuite

## The companion prototype (`?scene=companion`): the start of a run and the way through its screens.

const SCENE := "res://tests/scenes/companion.tscn"
const FAIRY: CompanionStats = preload("res://features/companion/fairy.tres")
const HEALER: CompanionStats = preload("res://features/companion/healer.tres")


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


func test_the_waves_grow_and_the_boss_waits_in_the_last_room() -> void:
	var simulation := _set_up(ElementState.Element.WATER)

	var waves := simulation.waves.arenas[0].plan.waves
	var boss := simulation.actor(simulation.exit_guard)
	assert_int(waves[1].enemies.size()).is_greater(waves[0].enemies.size())
	assert_object(boss.stats.volley).is_not_null()
	assert_bool(boss.room.has_point(simulation.exit_point)).is_true()
	assert_object(waves[0].enemies[0].drops).is_null()


func test_a_run_is_offered_power_ups_for_cleared_rooms_only() -> void:
	var simulation := _set_up(ElementState.Element.WATER)

	var deck := simulation.power_ups.deck
	assert_bool(deck.after_waves).is_false()
	assert_array(deck.offer_ticks).is_empty()
	assert_int(simulation.rewards.heal_percent).is_greater(0)


func test_a_healer_is_offered_no_card_about_a_mark_or_an_attack_of_a_companion() -> void:
	var simulation := Simulation.new(1, Trial.bounds())
	Trial.set_up(simulation, HEALER, ElementState.Element.WATER)

	var cards := simulation.power_ups.deck.cards
	var titles := cards.map(func(card: PowerUp) -> String: return card.title)

	assert_array(titles).contains_exactly(["might", "vigor"])
	assert_int(_set_up(ElementState.Element.WATER).power_ups.deck.cards.size()).is_equal(6)


func test_each_floor_has_rooms_with_groups_and_one_that_shuts_on_the_way() -> void:
	for seed_value in range(1, 21):
		var dungeon := TrialFloor.make(seed_value)

		assert_int(dungeon.rooms.size()).is_between(6, 8)
		assert_int(TrialFloor.shut_room(dungeon)).is_greater(0)


func test_at_the_start_no_enemy_has_noticed_the_hero() -> void:
	for seed_value in range(1, 11):
		var simulation := Simulation.new(seed_value, Trial.bounds())
		Trial.set_up(simulation, FAIRY, ElementState.Element.WATER)
		var at := simulation.actor(1).position

		simulation.step()

		assert_bool(RewardRules.is_fighting(simulation)).is_false()
		assert_vector(simulation.actor(1).position).is_equal(at)
		assert_int(simulation.waves.arenas.size()).is_equal(1)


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
