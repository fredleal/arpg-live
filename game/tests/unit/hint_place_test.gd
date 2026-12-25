extends GdUnitTestSuite
## Where a hint goes: on the screen, over no body and no button.

const WIDE := Vector2(1280, 720)
const UPRIGHT := Vector2(720, 1558)
const SIZE := Vector2(500, 100)


func test_it_goes_to_the_middle_below_the_top_buttons() -> void:
	var at := HintSpot.pick(WIDE, SIZE, [], Vector2.INF)

	assert_vector(at).is_equal(Vector2(390, HintSpot.TOP))


func test_it_keeps_off_what_is_taken_wide_and_upright() -> void:
	for screen: Vector2 in [WIDE, UPRIGHT]:
		var taken: Array[Rect2] = [Rect2(0, 0, screen.x, 240), Rect2(screen / 2, Vector2(60, 90))]
		var at := HintSpot.pick(screen, SIZE, taken, Vector2.INF)
		var area := Rect2(at, SIZE)

		assert_bool(Rect2(Vector2.ZERO, screen).encloses(area)).is_true()
		for each: Rect2 in taken:
			assert_bool(area.intersects(each)).is_false()


func test_it_stays_where_it_is_while_that_is_free() -> void:
	var kept := Vector2(16, 400)

	assert_vector(HintSpot.pick(WIDE, SIZE, [], kept)).is_equal(kept)
	var taken: Array[Rect2] = [Rect2(20, 420, 10, 10)]
	assert_vector(HintSpot.pick(WIDE, SIZE, taken, kept)).is_not_equal(kept)


func test_without_a_free_place_there_is_none() -> void:
	var taken: Array[Rect2] = [Rect2(Vector2.ZERO, WIDE)]

	assert_vector(HintSpot.pick(WIDE, SIZE, taken, Vector2.INF)).is_equal(Vector2.INF)
