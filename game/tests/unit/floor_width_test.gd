extends GdUnitTestSuite
## Where a floor is narrower than a corridor, also when there is another way around.

## Each floor has a ring, so every wide square can be reached from every other the long way.
const SHIFTED_SIDE_BY_SIDE: Array[String] = [
	"........",
	"........",
	"..##..##",
	"..##....",
	"..####..",
	"..####..",
	"........",
	"........",
]
const SHIFTED_CORNER_TO_CORNER: Array[String] = [
	"..........",
	"..........",
	"..#..###..",
	"..#..###..",
	"..#...##..",
	"..##..##..",
	"..##..##..",
	"..##..##..",
	"..........",
	"..........",
]


func test_a_floor_of_squares_in_a_ring_has_no_narrow_spot() -> void:
	var ring := PackedStringArray(["....", "....", "....", "...."])

	assert_that(FloorWidth.narrow_spot(ring, 2)).is_equal(FloorWidth.NONE)


func test_one_tile_of_contact_between_shifted_squares_is_narrow() -> void:
	var rows := PackedStringArray(SHIFTED_SIDE_BY_SIDE)

	assert_that(FloorWidth.narrow_spot(rows, 2)).is_not_equal(FloorWidth.NONE)
	assert_bool(DungeonFaults._has_narrow_floor(rows, 2)).is_true()


func test_one_tile_shared_by_two_squares_is_narrow() -> void:
	var rows := PackedStringArray(SHIFTED_CORNER_TO_CORNER)

	assert_that(FloorWidth.narrow_spot(rows, 2)).is_not_equal(FloorWidth.NONE)
	assert_bool(DungeonFaults._has_narrow_floor(rows, 2)).is_true()


func test_widening_leaves_no_narrow_spot() -> void:
	for tiles: Array[String] in [SHIFTED_SIDE_BY_SIDE, SHIFTED_CORNER_TO_CORNER]:
		var rows := FloorWidth.widened(PackedStringArray(tiles), 2)

		assert_bool(DungeonFaults._has_narrow_floor(rows, 2)).is_false()


func test_no_floor_is_narrow_for_corridors_of_one_tile() -> void:
	var rows: PackedStringArray = ["....", ".#..", ".##.", "#..."]

	assert_that(FloorWidth.narrow_spot(rows, 1)).is_equal(FloorWidth.NONE)
	assert_array(FloorWidth.widened(rows, 1)).is_equal(rows)
