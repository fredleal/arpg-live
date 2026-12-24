extends GdUnitTestSuite


func test_physics_runs_at_60_ticks_per_second() -> void:
	assert_int(Engine.physics_ticks_per_second).is_equal(Simulation.TICKS_PER_SECOND)


func test_commands_reach_the_next_tick_only_once() -> void:
	var world: World = auto_free(World.new())
	var stats := ActorStats.new()
	stats.speed = 6.0
	stats.max_health = 10
	world.start(Rect2(-8, -8, 16, 16))
	var id := world.simulation.add_actor(stats, Vector2.ZERO)
	world.send(SimCommand.move(id, Vector2(1, 0)))
	world.step()
	world.simulation.actor(id).order = SimActor.Order.NONE

	world.step()

	assert_float(world.simulation.actor(id).position.x).is_equal_approx(0.1, 0.001)


func test_emits_one_signal_per_tick_with_its_events() -> void:
	var world: World = auto_free(World.new())
	var ticks: Array[Array] = []
	world.ticked.connect(func(events: Array[SimEvent]) -> void: ticks.append(events))

	world.step()
	world.step()

	assert_int(ticks.size()).is_equal(2)
	assert_array(ticks[0]).is_empty()


func test_start_takes_the_walkable_area_from_the_caller() -> void:
	var world: World = auto_free(World.new())
	var stats := ActorStats.new()
	stats.max_health = 10

	world.start(Rect2(-2, -3, 4, 6))
	var id := world.simulation.add_actor(stats, Vector2(100, 100))

	assert_that(world.simulation.actor(id).position).is_equal(Vector2(2, 3))


func test_each_physics_frame_advances_one_tick() -> void:
	var world: World = auto_free(World.new())
	add_child(world)
	await get_tree().physics_frame
	var before := world.simulation.tick_count

	for i in 5:
		await get_tree().physics_frame

	assert_int(world.simulation.tick_count - before).is_equal(5)
