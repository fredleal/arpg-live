extends GdUnitTestSuite
## The frame times of the phone test: the ones of the crowd scene, for as long as it says.

const SECOND := 1_000_000


func test_it_measures_as_long_as_it_is_told_and_not_the_first_second() -> void:
	var times := PhoneTimes.new(21 * SECOND)
	for second in 21:
		times.add(second * SECOND)
	assert_bool(times.is_done()).is_false()
	assert_int(times.seconds_left()).is_equal(1)

	times.add(21 * SECOND)
	times.add(22 * SECOND)

	assert_bool(times.is_done()).is_true()
	assert_int(times.seconds_left()).is_equal(0)
	assert_int(times.frames().size()).is_equal(20)
