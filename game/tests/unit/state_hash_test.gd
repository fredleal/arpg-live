extends GdUnitTestSuite


func test_the_text_lists_the_tick_and_each_actor_in_millimeters() -> void:
	var stats := ActorStats.new()
	stats.max_health = 10
	var simulation := Simulation.new(0, Rect2(-8, -8, 16, 16))
	simulation.add_actor(stats, Vector2(1.2346, -0.5))
	simulation.add_actor(stats, Vector2.ZERO)
	simulation.step()

	var text := StateHash.text(simulation)

	assert_str(text).is_equal("tick 1\nactor 1 1235 -500 10\nactor 2 0 0 10\n")
	assert_str(StateHash.of(simulation)).is_equal(text.sha256_text())


func test_an_exit_adds_its_line_in_millimeters() -> void:
	var simulation := Simulation.new(0, Rect2(-8, -8, 16, 16))
	simulation.exit_point = Vector2(2.5, -1)
	simulation.exit_radius = 0.75

	assert_str(StateHash.text(simulation)).is_equal("tick 0\nexit 2500 -1000 750\n")
