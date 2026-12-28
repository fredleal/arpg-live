extends GdUnitTestSuite

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const EXIT := Vector2(9, 0)


func _room() -> Simulation:
	var simulation := Simulation.new(1, Rect2(-10, -10, 20, 20))
	simulation.exit_point = EXIT
	simulation.exit_radius = 1.0
	simulation.add_actor(DungeonRun.HERO_STATS, Vector2.ZERO)
	return simulation


func test_with_no_enemy_near_the_robot_walks_to_the_exit() -> void:
	var simulation := _room()
	simulation.add_actor(RULES.enemy, Vector2(-9, -9))

	var commands := DungeonRobot.commands(simulation)

	assert_int(commands.size()).is_equal(1)
	assert_int(commands[0].order).is_equal(SimActor.Order.MOVE)
	assert_vector(commands[0].point).is_equal(EXIT)


func test_the_robot_attacks_the_nearest_enemy_it_sees() -> void:
	var simulation := _room()
	simulation.add_actor(RULES.enemy, Vector2(0, 5))
	var near := simulation.add_actor(RULES.enemy, Vector2(0, -3))

	var commands := DungeonRobot.commands(simulation)

	assert_int(commands[0].order).is_equal(SimActor.Order.ATTACK)
	assert_int(commands[0].target).is_equal(near)


## A player taps once: the order stays until it is done.
func test_the_robot_does_not_repeat_an_order() -> void:
	var simulation := _room()
	simulation.step(DungeonRobot.commands(simulation))

	assert_array(DungeonRobot.commands(simulation)).is_empty()


func test_a_dungeon_is_played_to_its_exit_the_same_way_each_time() -> void:
	var first := DungeonPlay.new(1).play()

	assert_dict(DungeonPlay.new(1).play()).is_equal(first)
	assert_dict(first["failure"]).is_empty()
	assert_int(first["outcome"]).is_not_equal(Outcome.Result.ONGOING)


func test_a_run_goes_down_while_its_floors_are_won() -> void:
	var won := DungeonPlay.careful(3).play()

	assert_int(won["floor"]).is_equal(3)


func test_a_run_stops_at_its_limit_of_ticks() -> void:
	var run := DungeonPlay.new(1)
	run.limit = 10

	var result := run.play()

	assert_int(result["ticks"]).is_equal(10)
	assert_int(result["outcome"]).is_equal(Outcome.Result.ONGOING)


func test_a_broken_rule_is_reported_with_its_seed_and_recording() -> void:
	var run := DungeonPlay.new(2)
	run.after_step = func(simulation: Simulation) -> void:
		if simulation.tick_count == 3:
			var death := SimEvent.new(SimEvent.Kind.DEATH, 1)
			simulation.events.append_array([death, death])

	var failure: Dictionary = run.play()["failure"]

	assert_int(failure["seed"]).is_equal(2)
	assert_int(failure["tick"]).is_equal(3)
	assert_int(run.recording["ticks"]).is_equal(3)


func test_the_report_counts_wins_deaths_and_stopped_runs() -> void:
	var report := DungeonReport.new()
	report.add(1, {"outcome": Outcome.Result.WON, "ticks": 100, "killer": ""})
	report.add(2, {"outcome": Outcome.Result.LOST, "ticks": 300, "killer": "enemy", "floor": 2})
	report.add(3, {"outcome": Outcome.Result.ONGOING, "ticks": 500, "killer": ""})

	var summary := report.summary()

	assert_int(summary["dungeons"]).is_equal(3)
	assert_int(summary["won"]).is_equal(1)
	assert_int(summary["lost"]).is_equal(1)
	assert_dict(summary["lost_on_floor"]).is_equal({2: 1})
	assert_dict(summary["killed_by"]).is_equal({"enemy": 1})
	assert_array(summary["stopped_seeds"]).is_equal([3])
	assert_int(summary["shortest_won_ticks"]).is_equal(100)
	assert_float(summary["average_ticks"]).is_equal(300.0)
	assert_int(summary["longest_ticks"]).is_equal(500)


func test_the_report_sums_up_each_kind_and_the_health_left() -> void:
	var report := DungeonReport.new()
	var won := {"outcome": Outcome.Result.WON, "ticks": 100, "killer": "", "health_left": 40}
	report.add(1, won.merged({"met": ["brute"], "killed": {"brute": 2}}))
	var lost := {"outcome": Outcome.Result.LOST, "ticks": 90, "killer": "brute", "health_left": 0}
	report.add(2, lost.merged({"met": ["brute"], "killed": {"brute": 1}}))

	var summary := report.summary()

	assert_dict(summary["by_kind"]).is_equal({"brute": {"met": 2, "won": 1, "killed": 3}})
	assert_float(summary["average_health_left_won"]).is_equal(40.0)


func test_the_same_seeds_give_the_same_dungeon_report() -> void:
	var report := DungeonReport.run(1, 2)

	assert_dict(DungeonReport.run(1, 2)).is_equal(report)
	assert_int(report["dungeons"]).is_equal(2)
	assert_dict(report["failure"]).is_empty()


func test_parts_report_the_same_as_the_whole() -> void:
	var results: Array[Dictionary] = []
	for part in 2:
		var share := DungeonReport.share(3, part, 2)
		results.append_array(DungeonReport.play(1 + share.x, share.y))

	assert_dict(DungeonReport.of(1, results)).is_equal(DungeonReport.run(1, 3))


func test_every_run_is_in_one_part_whatever_their_number() -> void:
	for parts in range(1, 17):
		var next := 0
		for part in parts:
			var share := DungeonReport.share(75, part, parts)
			assert_int(share.x).is_equal(next)
			assert_int(share.y).is_between(75 / parts, 75 / parts + 1)
			next += share.y
		assert_int(next).is_equal(75)
