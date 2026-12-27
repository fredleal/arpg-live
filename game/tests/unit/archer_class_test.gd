extends GdUnitTestSuite
## The archer as a class: its numbers, and how it fights a crowd when a robot plays it.

const SEEDS := 5


func test_the_archer_has_medium_health_a_bow_and_four_skills() -> void:
	var archer := HeroClasses.in_query("?class=archer")

	var stats := archer.armed_stats()

	assert_str(archer.id()).is_equal("archer")
	assert_int(stats.max_health).is_between(61, 99)
	assert_str(archer.weapon.title).is_equal("WEAPON_BOW")
	assert_float(stats.attack.arrow_speed).is_greater(0.0)
	assert_int(stats.attack.walk_percent).is_greater(0)
	assert_int(stats.heavy.pierce).is_equal(-1)
	(
		assert_array(
			stats.skills.map(func(each: CommandAbility) -> int: return each.kills_to_fill())
		)
		. contains_exactly([0, 0, 0, 25])
	)


func test_the_bow_shoots_while_the_archer_walks() -> void:
	var trial := AreaTrial.new(HeroClasses.named("archer"), _nothing, 1)
	var hero := trial.simulation.actor(1)
	trial.simulation.add_actor(AreaTrial.ENEMY, hero.position + Vector2(5, 0))
	var from := hero.position

	trial.simulation.step([SimCommand.move(1, from + Vector2(0, 5))])

	assert_int(trial.simulation.arrows.size()).is_equal(1)
	assert_vector(hero.position).is_not_equal(from)


func test_a_robot_reaches_groups_and_hardly_stands_still() -> void:
	var reached := 0.0
	var standing := 0.0
	for seed_value in SEEDS:
		var trial := _fight("archer", ArcherRobot.commands, seed_value)
		reached += trial.average_reached() / SEEDS
		standing += trial.standing_share() / SEEDS

		assert_int(trial.casts.size()).is_greater(2)
	assert_float(reached).is_greater_equal(3.0)
	assert_float(standing).is_less(0.2)


func test_the_table_of_the_robot_beside_the_warrior() -> void:
	for each: Array in [["archer", ArcherRobot.commands], ["warrior", DungeonRobot.commands]]:
		var trial := _fight(each[0], each[1], 1)
		var values := [each[0], trial.average_reached(), trial.standing_share() * 100.0]
		values += [
			trial.ticks / Simulation.TICKS_PER_SECOND, trial.simulation.actor(1).health.current
		]
		print("%s: %.1f per area hit, %.0f%% still, %d s, %d health" % values)
		print("  " + "\n  ".join(trial.lines()))

		assert_int(trial.ticks).is_greater(0)


func _fight(name: String, robot: Callable, seed_value: int) -> AreaTrial:
	var trial := AreaTrial.new(HeroClasses.named(name), robot, seed_value)
	trial.run()
	return trial


func _nothing(_simulation: Simulation) -> Array[SimCommand]:
	return []
