extends GdUnitTestSuite
## The counters of the robot fights.


func test_counts_the_hits_damage_deaths_and_commands_of_each_tick() -> void:
	var simulation := Simulation.new(0, Rect2(-5, -5, 10, 10))
	for index in 2:
		simulation.add_actor(Fight.ENEMY_STATS, Vector2(index * 0.5, 0))
	var tally := FightTally.new()
	var commands: Array[SimCommand] = [SimCommand.attack(1, 2), SimCommand.attack(1, 1)]

	simulation.step(commands)
	tally.add_tick(simulation, commands.size())
	for tick in Fight.ENEMY_STATS.attack.prepare_ticks:
		simulation.step()
		tally.add_tick(simulation, 0)
	simulation.step()
	simulation.events = [SimEvent.new(SimEvent.Kind.DEATH, 2)]
	tally.add_tick(simulation, 0)

	var damage := Fight.ENEMY_STATS.attack.damage
	var counts := tally.counts
	assert_array([counts["hits"], counts["damage"], counts["deaths"]]).is_equal([1, damage, 1])
	assert_int(counts["commands_sent"]).is_equal(2)
	assert_int(counts["commands_ignored"]["own target"]).is_equal(1)
	assert_int(counts["commands_ignored"]["dead actor"]).is_equal(0)


func test_sums_up_wins_time_limits_and_lengths() -> void:
	var total := FightTally.new()
	total.add_fight(_fight(30, Outcome.Result.WON))
	total.add_fight(_fight(10, Outcome.Result.LOST))
	total.add_fight(_fight(RobotFight.LIMIT, Outcome.Result.ONGOING))

	var counts := total.summary()

	var wins := [counts["hero_wins"], counts["enemy_wins"], counts["time_limit"]]
	assert_array(wins).is_equal([1, 1, 1])
	assert_int(counts["shortest_ticks"]).is_equal(10)
	assert_int(counts["longest_ticks"]).is_equal(RobotFight.LIMIT)
	assert_float(counts["average_ticks"]).is_equal(snappedf((40 + RobotFight.LIMIT) / 3.0, 0.01))


func test_adds_up_the_counts_of_the_fights() -> void:
	var total := FightTally.new()
	var fight := _fight(5, Outcome.Result.WON)
	fight["counts"]["hits"] = 2
	fight["counts"]["commands_ignored"]["dead actor"] = 3

	total.add_fight(fight)
	total.add_fight(fight)

	assert_int(total.summary()["hits"]).is_equal(4)
	assert_int(total.summary()["commands_ignored"]["dead actor"]).is_equal(6)


func _fight(ticks: int, outcome: Outcome.Result) -> Dictionary:
	return {"ticks": ticks, "outcome": outcome, "counts": FightTally.new().counts}
