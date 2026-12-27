extends GdUnitTestSuite
## The published game warns before every hit, and walking avoids it (#332).

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const HABITS: RobotHabits = preload("res://features/simulate/careful_habits.tres")


## The hero at the start and one enemy of `kind` at `at`, which has just begun its attack.
func _warned(kind: ActorStats, at: Vector2) -> Simulation:
	var simulation := Simulation.new(1, Rect2(-12, -12, 24, 24))
	var hero := simulation.actor(simulation.add_actor(DungeonRun.HERO_STATS, Vector2.ZERO))
	var enemy := simulation.actor(simulation.add_actor(kind, at))
	PrepareRules.begin(simulation, enemy, hero)
	return simulation


## Health the hero loses until well after the strike, while it walks to `to`.
func _lost_walking(simulation: Simulation, to: Vector2) -> int:
	var hero := simulation.actor(Outcome.HERO)
	var commands: Array[SimCommand] = [SimCommand.move(hero.id, to)]
	for tick in 90:
		simulation.step(commands)
		commands = []
	return hero.health.maximum - hero.health.current


func test_the_common_enemy_misses_a_hero_who_walks_away() -> void:
	var simulation := _warned(RULES.enemy, Vector2(0, 1.4))

	assert_int(_lost_walking(simulation, Vector2(0, -8))).is_equal(0)


func test_the_archer_misses_a_hero_who_walks_to_the_side() -> void:
	var simulation := _warned(RULES.more_enemies[1], Vector2(0, 7))

	assert_int(_lost_walking(simulation, Vector2(8, 0))).is_equal(0)


func test_the_healer_warns_and_misses_a_hero_who_walks_to_the_side() -> void:
	var simulation := _warned(RULES.healer, Vector2(0, 5))

	assert_int(simulation.actor(2).preparing).is_not_equal(0)
	assert_int(_lost_walking(simulation, Vector2(8, 0))).is_equal(0)


func test_two_close_attacks_at_once_are_prepared_in_a_dungeon() -> void:
	var dungeon := DungeonGenerator.generate(RULES, 1)
	var simulation := Simulation.new(1, DungeonRun.bounds_of(dungeon))

	DungeonRun.fill(simulation, dungeon, RULES)

	assert_int(simulation.close_attackers).is_equal(2)


func test_the_first_floor_has_enemies_alone_or_in_pairs() -> void:
	var rules := DungeonDescent.FLOORS.floors[0].applied_to(RULES)
	for seed_value in range(1, 21):
		for group in DungeonGenerator.generate(rules, seed_value).enemies:
			assert_int(group.size()).is_less_equal(2)


func test_the_walking_robot_leaves_the_area_of_a_warning_without_a_dash() -> void:
	var simulation := _warned(RULES.enemy, Vector2(0, 1.4))
	var robot := WalkingRobot.new(HABITS)
	robot.commands(simulation)
	simulation.tick_count += HABITS.reaction_ticks

	var commands := robot.commands(simulation)

	assert_int(commands[0].order).is_equal(SimActor.Order.MOVE)
