extends GdUnitTestSuite
## The mage as a class, its robot and what is drawn of its skills. Its rules are in the scenarios.

const SCENE := "res://tests/scenes/mage.tscn"
const SEEDS := 3


func test_the_link_and_the_choice_offer_the_mage_with_low_health_and_its_staff() -> void:
	var mage := HeroClasses.in_query("?class=mage")

	var stats := mage.armed_stats()

	assert_array(HeroClasses.playable()).contains([mage])
	assert_int(stats.max_health).is_less(HeroClasses.named("warrior").armed_stats().max_health)
	assert_float(stats.attack.burst_radius).is_equal(1.5)
	assert_int(stats.heavy.burn_ticks).is_equal(180)
	(
		assert_array(
			stats.skills.map(func(each: CommandAbility) -> String: return each.command_name())
		)
		. contains_exactly(["vortex", "ice_wave", "blink", "meteor"])
	)


func test_its_robot_reaches_groups_and_keeps_moving() -> void:
	var enemies := 0.0
	var still := 0.0
	for seed_value in range(1, SEEDS + 1):
		var simulation := MageArena.make(seed_value, HeroClasses.named("mage"))
		var run := MageArena.play(simulation, MageRobot.new(DungeonPlay.HABITS).commands)
		enemies += run["areas"].average()
		still += run["still"]

		assert_int(run["left"]).is_equal(0)

	assert_float(enemies / SEEDS).is_greater_equal(3.0)
	assert_float(still / SEEDS).is_less(20.0)


func test_a_run_kept_with_ground_burning_goes_on_the_same() -> void:
	var simulation := MageArena.make(1, HeroClasses.named("mage"))
	var robot := MageRobot.new(DungeonPlay.HABITS)
	while simulation.zones.is_empty() and simulation.tick_count < 600:
		simulation.step(robot.commands(simulation))

	var restored := Snapshot.restore(Snapshot.take(simulation))

	assert_array(restored.zones).is_not_empty()
	for tick in 90:
		simulation.step()
		restored.step()
	assert_str(StateHash.of(restored)).is_equal(StateHash.of(simulation))


func test_the_scene_draws_what_the_skills_leave() -> void:
	var runner := scene_runner(SCENE)
	await runner.simulate_frames(2)
	var effects: CombatEffects = runner.scene().get_node("CombatEffects")

	assert_int(effects.mage.shown().x).is_greater(0)
	assert_int(effects.mage.shown().y).is_greater(0)
