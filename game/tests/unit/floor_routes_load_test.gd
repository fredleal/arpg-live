extends GdUnitTestSuite
## What walls may cost in one tick (issue #112).

## The right column is shut off.
const SHUT := ["...#.", "...#.", "...#."]


func test_a_move_order_to_the_same_tile_keeps_the_way() -> void:
	var simulation := _room(RouteActors.WALL, 1)
	simulation.step([SimCommand.move(1, Vector2(0.5, 0.5))])

	simulation.step([SimCommand.move(1, Vector2(0.6, 0.4))])

	assert_int(simulation.routes().paths.searches).is_equal(1)


func test_a_move_order_to_another_tile_searches_again() -> void:
	var simulation := _room(RouteActors.WALL, 1)
	simulation.step([SimCommand.move(1, Vector2(0.5, 0.5))])

	simulation.step([SimCommand.move(1, Vector2(1.5, 0.5))])

	assert_int(simulation.routes().paths.searches).is_equal(2)


func test_prey_in_a_closed_part_is_looked_for_once_while_it_stays_on_its_tile() -> void:
	var simulation := _room(SHUT, 1)
	var prey := simulation.add_actor(RouteActors.stats(), Vector2(4.5, 1.5))
	simulation.step([SimCommand.attack(1, prey)])

	simulation.actor(prey).position = Vector2(4.4, 1.6)
	for tick in 30:
		simulation.step()

	assert_int(simulation.routes().scans).is_equal(1)


func test_the_closest_point_is_the_one_the_whole_floor_gives() -> void:
	var rows := PackedStringArray(["..#..#.", ".##..#.", "..#....", "#####..", "....#.."])
	var map := FloorMap.new(Vector2i(-3, -2), rows)
	var routes := FloorRoutes.new(map)
	var rng := Rng.new(1)

	for turn in 300:
		# Halves of a tile, so that many points are as far from one tile as from another.
		var point := Vector2(rng.range_int(-10, 12), rng.range_int(-8, 10)) * 0.5
		var whole := FloorMap.new(map.origin, _only_the_left_part(rows))
		assert_vector(routes.reachable(Vector2(-2.5, -1.5), point)).is_equal(whole.nearest(point))


func test_only_some_walkers_search_in_one_tick_and_the_others_wait() -> void:
	var limit := FloorRoutes.SEARCHES_PER_TICK
	var simulation := _room(RouteActors.WALL, limit + 2)

	simulation.step(_all_move(limit + 2))

	assert_int(simulation.routes().paths.searches).is_equal(limit)
	assert_vector(simulation.actor(limit + 1).position).is_equal(Vector2(0.5, 2.5))
	simulation.step()
	assert_int(simulation.routes().paths.searches).is_equal(limit + 2)
	assert_vector(simulation.actor(limit + 1).position).is_not_equal(Vector2(0.5, 2.5))


## Walkers below the wall, all at the same place.
func _room(rows: Array, walkers: int) -> Simulation:
	var simulation := Simulation.new(1, Rect2(0, 0, 5, 3))
	simulation.floor_map = FloorMap.new(Vector2i.ZERO, PackedStringArray(rows))
	for walker in walkers:
		simulation.add_actor(RouteActors.stats(), Vector2(0.5, 2.5))
	return simulation


func _all_move(walkers: int) -> Array[SimCommand]:
	var commands: Array[SimCommand] = []
	for id in range(1, walkers + 1):
		commands.append(SimCommand.move(id, Vector2(0.5, 0.5)))
	return commands


## The part of the floor that the tile (0, 0) is in.
func _only_the_left_part(rows: PackedStringArray) -> PackedStringArray:
	var steps := TileSteps.from(rows, Vector2i.ZERO)
	var part := PackedStringArray()
	for y in rows.size():
		var row := ""
		for x in rows[y].length():
			row += FloorMap.WALL if steps[y * rows[y].length() + x] < 0 else FloorMap.FLOOR
		part.append(row)
	return part


## A pasted situation can hold such a floor: linking all of it at once took seconds (issue #112).
func test_a_floor_with_many_corners_is_not_linked_all_at_once() -> void:
	var rows := PackedStringArray()
	for y in 48:
		rows.append(".#.".repeat(16) if y % 3 == 1 else "...".repeat(16))
	var paths := PathFinder.new(FloorMap.new(Vector2i.ZERO, rows))

	assert_int(paths.linked_corners()).is_equal(0)


func test_a_floor_of_a_room_is_linked_when_it_is_set_up() -> void:
	var paths := PathFinder.new(FloorMap.new(Vector2i.ZERO, PackedStringArray(RouteActors.WALL)))

	assert_int(paths.linked_corners()).is_greater(0)
