extends GdUnitTestSuite

## A wall across the room, open at its right end.
const WALL := [".....", "####.", "....."]


func test_an_attacker_does_not_search_again_while_its_target_stays_on_one_tile() -> void:
	var simulation := _chase()

	_run(simulation, 30)
	simulation.actor(1).position = Vector2(0.6, 0.4)
	_run(simulation, 30)

	assert_int(simulation.routes().paths.searches).is_equal(1)


func test_an_attacker_searches_again_when_its_target_changes_tile() -> void:
	var simulation := _chase()

	_run(simulation, 30)
	simulation.actor(1).position = Vector2(1.5, 0.5)
	_run(simulation, 1)

	assert_int(simulation.routes().paths.searches).is_equal(2)


func test_the_way_turns_only_at_the_corners_of_walls() -> void:
	var paths := PathFinder.new(FloorMap.new(Vector2i.ZERO, PackedStringArray(WALL)))

	assert_array(paths.find(Vector2(0.5, 2.5), Vector2(0.5, 0.5))).contains_exactly(
		[Vector2(4, 2), Vector2(4, 1)]
	)


func test_there_is_no_way_to_a_part_of_the_floor_that_is_shut() -> void:
	var routes := FloorRoutes.new(FloorMap.new(Vector2i(-2, 0), PackedStringArray([".#."])))

	assert_vector(routes.reachable(Vector2(-1.5, 0.5), Vector2(0.5, 0.5))).is_equal(
		Vector2(-1, 0.5)
	)


func _chase() -> Simulation:
	var simulation := Simulation.new(1, Rect2(0, 0, 5, 3))
	simulation.floor_map = FloorMap.new(Vector2i.ZERO, PackedStringArray(WALL))
	var stats := ActorStats.new()
	stats.speed = 3.0
	stats.max_health = 10
	stats.attack = AttackStats.new()
	stats.attack.reach = 0.5
	simulation.add_actor(stats, Vector2(0.5, 0.5))
	simulation.add_actor(stats, Vector2(0.5, 2.5))
	simulation.step([SimCommand.attack(2, 1)])
	return simulation


func _run(simulation: Simulation, ticks: int) -> void:
	for tick in ticks:
		simulation.step()
