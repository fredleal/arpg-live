extends GdUnitTestSuite
## The parts of sides that no scenario shows: what is written and why an order is ignored.


func test_a_side_is_written_and_read_again_and_left_out_when_there_is_none() -> void:
	var stats := ActorStats.new()
	assert_bool(ActorData.write(stats, Vector2.ZERO, 0).has("side")).is_false()
	stats.side = 2
	var data := ActorData.write(stats, Vector2.ZERO, 0)
	assert_int(ActorData.read_stats(data, "actor", DataCheck.new()).side).is_equal(2)


func test_an_attack_on_an_ally_is_ignored_with_its_reason() -> void:
	var simulation := Simulation.new(1, Rect2(-5, -5, 10, 10))
	var stats := ActorStats.new()
	stats.max_health = 10
	stats.side = 1
	stats.attack = AttackStats.new()
	stats.attack.damage = 1
	simulation.add_actor(stats, Vector2.ZERO)
	simulation.add_actor(stats, Vector2.RIGHT)
	simulation.step([SimCommand.attack(1, 2)])
	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.FRIENDLY_TARGET)
