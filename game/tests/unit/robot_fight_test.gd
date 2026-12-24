extends GdUnitTestSuite


func test_the_same_seed_gives_the_same_fight() -> void:
	var first := RobotFight.new(5).play()
	var second := RobotFight.new(5).play()

	assert_dict(second).is_equal(first)
	assert_dict(first["failure"]).is_empty()
	assert_str(RobotFight.new(6).play()["hash"]).is_not_equal(first["hash"])


func test_the_same_seeds_give_the_same_report() -> void:
	var report := SimulateReport.run(3, 4)

	assert_dict(SimulateReport.run(3, 4)).is_equal(report)
	assert_int(report["fights"]).is_equal(4)
	assert_dict(report["failure"]).is_empty()


func test_the_robot_sends_valid_and_strange_commands() -> void:
	var simulation := Simulation.new(0, Rect2(-5, -5, 10, 10))
	for index in 3:
		simulation.add_actor(Fight.ENEMY_STATS, Vector2(index, 0))
	var robot := Robot.new(Rng.new(1))
	var sent: Array[SimCommand] = []
	for tick in 2000:
		sent.append_array(robot.commands(simulation))
	var attacks := sent.filter(func(c: SimCommand) -> bool: return c.order == SimActor.Order.ATTACK)

	assert_bool(sent.any(func(c: SimCommand) -> bool: return c.actor > 3)).is_true()
	assert_bool(attacks.any(func(c: SimCommand) -> bool: return c.target > 3)).is_true()
	assert_bool(attacks.any(func(c: SimCommand) -> bool: return c.target == c.actor)).is_true()
	assert_bool(sent.any(func(c: SimCommand) -> bool: return _outside(c, simulation))).is_true()


func _outside(command: SimCommand, simulation: Simulation) -> bool:
	return command.order == SimActor.Order.MOVE and not simulation.bounds.has_point(command.point)


## A rule broken on purpose: at tick 9 someone is reported dead a second time, or for nothing.
func test_a_broken_rule_cuts_the_recording_at_its_tick() -> void:
	var fight := RobotFight.new(5)
	fight.after_step = func(simulation: Simulation) -> void:
		if simulation.tick_count == 9:
			var death := SimEvent.new(SimEvent.Kind.DEATH, 1)
			simulation.events.append_array([death, death])

	var failure: Dictionary = fight.play()["failure"]

	assert_str(failure["rule"]).is_equal("death reported once")
	assert_int(failure["tick"]).is_equal(9)
	assert_int(fight.recording["ticks"]).is_equal(9)
	var check := DataCheck.new()
	var replayed := Recording.replay(fight.recording, check)
	assert_array(check.errors).is_empty()
	assert_str(StateHash.of(replayed)).is_equal(failure["hash"])


## The recording gets an actor that the fight did not have, so its replay ends elsewhere.
func test_a_replay_that_ends_in_another_state_is_caught() -> void:
	var fight := RobotFight.new(5)
	fight.after_step = func(simulation: Simulation) -> void:
		if simulation.tick_count == 1:
			fight.recording["actors"].append(fight.recording["actors"][0].duplicate(true))

	var failure: Dictionary = fight.play()["failure"]

	assert_str(failure.get("rule", "")).is_equal("replay gives the same state")
