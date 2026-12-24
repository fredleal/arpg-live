extends GdUnitTestSuite

## A wall in the middle of a room of 3 by 3 tiles.
const PILLAR := ["...", ".#.", "..."]


func test_the_floor_includes_its_edges_and_nothing_outside() -> void:
	var map := _map(PILLAR)

	for point: Vector2 in [Vector2(0, 0), Vector2(3, 3), Vector2(1, 1.5), Vector2(2, 2)]:
		assert_bool(map.is_floor(point)).is_true()
	for point: Vector2 in [Vector2(1.5, 1.5), Vector2(-0.1, 0), Vector2(3.1, 1)]:
		assert_bool(map.is_floor(point)).is_false()


func test_the_nearest_point_of_a_tie_is_in_the_first_tile_by_row_then_column() -> void:
	assert_vector(_map(PILLAR).nearest(Vector2(1.5, 1.5))).is_equal(Vector2(1.5, 1))
	assert_vector(_map([".#."]).nearest(Vector2(1.5, 0.5))).is_equal(Vector2(1, 0.5))


func test_a_floor_point_is_its_own_nearest_point() -> void:
	assert_vector(_map(PILLAR).nearest(Vector2(0.3, 2.7))).is_equal(Vector2(0.3, 2.7))


## Its squared distance to every tile is infinite.
func test_a_point_very_far_away_still_goes_to_the_floor() -> void:
	assert_bool(_map(PILLAR).is_floor(_map(PILLAR).nearest(Vector2(1e20, 1e20)))).is_true()


func test_a_free_step_ends_exactly_where_it_aims() -> void:
	var to := Vector2(0.9, 2.7)

	assert_bool(_map(PILLAR).slide(Vector2(0.2, 0.3), to) == to).is_true()


func test_a_step_does_not_jump_a_wall() -> void:
	assert_vector(_map(PILLAR).slide(Vector2(0.5, 1.5), Vector2(2.5, 1.5))).is_equal(
		Vector2(1, 1.5)
	)
	assert_vector(_map(PILLAR).slide(Vector2(1.5, 2.5), Vector2(1.5, 0.5))).is_equal(
		Vector2(1.5, 2)
	)


func test_a_step_stops_at_the_edge_of_the_room() -> void:
	assert_vector(_map(PILLAR).slide(Vector2(0.5, 0.5), Vector2(-50, 0.5))).is_equal(
		Vector2(0, 0.5)
	)


func test_a_floor_starts_at_the_corner_of_its_room() -> void:
	var map := FloorMap.new(Vector2i(-2, -1), PackedStringArray([".#"]))

	assert_bool(map.is_floor(Vector2(-1.5, -0.5))).is_true()
	assert_bool(map.is_floor(Vector2(-0.5, -0.5))).is_false()


## `point - origin` as a Vector2 would round this point onto the edge of the floor.
func test_a_point_barely_inside_a_wall_is_not_floor() -> void:
	var map := FloorMap.new(Vector2i(0, -1), PackedStringArray(["#", "."]))
	var inside := Vector2(0.5, -0.000000001)

	assert_bool(map.is_floor(inside)).is_false()
	assert_vector(map.nearest(inside)).is_equal(Vector2(0.5, 0))


func _map(rows: Array) -> FloorMap:
	return FloorMap.new(Vector2i.ZERO, PackedStringArray(rows))
