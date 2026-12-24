extends GdUnitTestSuite


func test_it_shows_the_health_of_its_actor() -> void:
	var world: World = auto_free(World.new())
	world.start(Rect2(-8, -8, 16, 16))
	var stats := ActorStats.new()
	stats.max_health = 10
	var id := world.simulation.add_actor(stats, Vector2.ZERO)
	var label: HealthLabel = auto_free(HealthLabel.new())

	label.follow(world, id)
	assert_str(label.text).is_equal("10 / 10")

	world.simulation.actor(id).health.apply_damage(4)
	label.refresh()
	assert_str(label.text).is_equal("6 / 10")
