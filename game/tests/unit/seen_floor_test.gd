extends GdUnitTestSuite

## Two floor areas with a wall between them, and a way round at the bottom.
const ROWS: PackedStringArray = ["..#..", "..#..", "....."]


func _seen() -> SeenFloor:
	return SeenFloor.new(FloorMap.new(Vector2i.ZERO, ROWS))


func test_nothing_is_seen_before_a_look() -> void:
	assert_bool(_seen().has(Vector2i(0, 0))).is_false()


func test_a_look_sees_the_floor_that_no_wall_blocks() -> void:
	var seen := _seen()

	var found := seen.look(Vector2(0.5, 0.5))

	assert_array(found).contains([Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 2)])
	assert_array(found).not_contains([Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)])
	assert_bool(seen.has(Vector2i(1, 1))).is_true()
	assert_bool(seen.has(Vector2i(4, 0))).is_false()


func test_a_look_returns_only_what_is_new() -> void:
	var seen := _seen()
	var first := seen.look(Vector2(0.5, 0.5))

	assert_array(seen.look(Vector2(0.5, 0.5))).is_empty()
	var more := seen.look(Vector2(4.5, 0.5))
	assert_array(more).contains([Vector2i(4, 0)])
	assert_array(more).not_contains(first)


func test_floor_beyond_the_range_is_not_seen() -> void:
	var rows: PackedStringArray = [FloorMap.FLOOR.repeat(20)]
	var seen := SeenFloor.new(FloorMap.new(Vector2i.ZERO, rows))

	seen.look(Vector2(0.5, 0.5))

	assert_bool(seen.has(Vector2i(int(SeenFloor.RANGE), 0))).is_true()
	assert_bool(seen.has(Vector2i(int(SeenFloor.RANGE) + 1, 0))).is_false()


func test_a_map_that_does_not_start_at_zero_is_counted_from_its_corner() -> void:
	var seen := SeenFloor.new(FloorMap.new(Vector2i(-10, 5), ["..."]))

	seen.look(Vector2(-9.5, 5.5))

	assert_bool(seen.has(Vector2i(2, 0))).is_true()
