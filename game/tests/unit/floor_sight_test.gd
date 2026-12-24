extends GdUnitTestSuite

## A wall in the middle of a room of 3 by 3 tiles.
const PILLAR := ["...", ".#.", "..."]


func test_a_wall_blocks_the_line() -> void:
	assert_bool(_is_clear(Vector2(0.5, 1.5), Vector2(2.5, 1.5))).is_false()
	assert_bool(_is_clear(Vector2(0.5, 0.5), Vector2(2.5, 2.5))).is_false()


func test_a_line_may_run_along_a_wall_and_touch_its_corner() -> void:
	assert_bool(_is_clear(Vector2(0.5, 1), Vector2(2.5, 1))).is_true()
	assert_bool(_is_clear(Vector2(0.5, 1.5), Vector2(1.5, 0.5))).is_true()


func test_a_line_does_not_cut_a_corner() -> void:
	assert_bool(_is_clear(Vector2(0.5, 1.6), Vector2(1.6, 0.6))).is_false()


func _is_clear(from: Vector2, to: Vector2) -> bool:
	return FloorSight.is_clear(FloorMap.new(Vector2i.ZERO, PackedStringArray(PILLAR)), from, to)
