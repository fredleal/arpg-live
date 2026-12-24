extends GdUnitTestSuite

const SECOND := 1_000_000


func test_sums_up_the_average_the_95th_percentile_and_the_worst() -> void:
	var window := TimeWindow.new()
	for duration in range(1, 101):
		window.add(duration, duration)

	assert_float(window.average()).is_equal(50.5)
	assert_float(window.percentile_95()).is_equal(95.0)
	assert_float(window.worst()).is_equal(100.0)


func test_forgets_what_is_older_than_5_seconds() -> void:
	var window := TimeWindow.new()
	window.add(0, 900)
	window.add(SECOND, 10)

	window.forget_old(5 * SECOND + 1)

	assert_int(window.count()).is_equal(1)
	assert_float(window.worst()).is_equal(10.0)


func test_an_empty_window_gives_zeros() -> void:
	var window := TimeWindow.new()

	assert_float(window.average()).is_equal(0.0)
	assert_float(window.percentile_95()).is_equal(0.0)
	assert_float(window.worst()).is_equal(0.0)


func test_counts_the_values_over_a_limit() -> void:
	var window := TimeWindow.new()
	for duration: int in [16_000, 16_666, 16_667, 40_000]:
		window.add(0, duration)

	assert_int(window.count_over(1_000_000.0 / 60)).is_equal(2)
