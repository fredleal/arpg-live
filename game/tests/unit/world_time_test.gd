extends GdUnitTestSuite

## Physics frames are counted in whole ticks, whatever the speed.


func test_speed_changes_the_ticks_per_frame() -> void:
	var world := _world()
	for speed: float in [0.25, 1.0, 4.0]:
		world.speed = speed
		var before := world.simulation.tick_count

		_frames(world, 8)

		assert_int(world.simulation.tick_count - before).is_equal(int(8 * speed))


func test_a_paused_world_does_not_advance() -> void:
	var world := _world()
	world.paused = true

	_frames(world, 8)

	assert_int(world.simulation.tick_count).is_equal(0)


func test_a_paused_world_advances_one_tick_when_asked() -> void:
	var world := _world()
	world.paused = true

	world.step()

	assert_int(world.simulation.tick_count).is_equal(1)


func test_the_same_commands_give_the_same_state_at_every_speed() -> void:
	var hashes := PackedStringArray()
	for speed: float in [0.25, 1.0, 4.0]:
		var world := _world()
		world.speed = speed
		# The actor is still walking at this tick, so a command that came late would show.
		while world.simulation.tick_count < 88:
			if world.simulation.tick_count == 40:
				world.send(SimCommand.move(1, Vector2(-3, 1)))
			_frames(world, 1)
		hashes.append(StateHash.of(world.simulation))

	assert_str(hashes[0]).is_equal(hashes[1])
	assert_str(hashes[2]).is_equal(hashes[1])


## One actor that already has somewhere to go.
func _world() -> World:
	var world: World = auto_free(World.new())
	var stats := ActorStats.new()
	stats.speed = 4.0
	stats.max_health = 10
	world.start(Rect2(-8, -8, 16, 16))
	world.simulation.add_actor(stats, Vector2.ZERO)
	world.send(SimCommand.move(1, Vector2(5, 5)))
	return world


func _frames(world: World, count: int) -> void:
	for frame in count:
		world._physics_process(1.0 / Simulation.TICKS_PER_SECOND)
