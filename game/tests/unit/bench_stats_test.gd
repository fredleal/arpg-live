extends GdUnitTestSuite


func test_the_average_is_the_sum_over_the_count() -> void:
	assert_float(BenchStats.average(PackedFloat64Array([1, 2, 6]))).is_equal(3.0)


func test_the_95th_percentile_is_the_value_that_95_percent_do_not_exceed() -> void:
	var values := PackedFloat64Array()
	for value in range(100, 0, -1):
		values.append(value)

	assert_float(BenchStats.percentile_95(values)).is_equal(95.0)
	assert_float(BenchStats.percentile_95(PackedFloat64Array([7]))).is_equal(7.0)


func test_the_spread_is_the_highest_minus_the_lowest_repetition() -> void:
	var summary := BenchStats.summary(PackedFloat64Array([10, 14, 12]))

	assert_float(summary["value"]).is_equal(12.0)
	assert_float(summary["spread"]).is_equal(4.0)


func test_a_difference_within_the_spread_is_no_change() -> void:
	var base := {"value": 100.0, "spread": 10.0}

	var verdict := BenchStats.verdict(base, {"value": 108.0, "spread": 2.0})

	assert_str(verdict).is_equal("no measurable change")


func test_a_difference_within_one_step_of_the_clock_is_no_change() -> void:
	var verdict := BenchStats.verdict({"value": 5.0, "spread": 0.0}, {"value": 6.0, "spread": 0.0})

	assert_str(verdict).is_equal("no measurable change")


func test_a_difference_beyond_the_spread_says_slower_or_faster() -> void:
	var base := {"value": 100.0, "spread": 4.0}

	var slower := BenchStats.verdict(base, {"value": 125.0, "spread": 5.0})
	var faster := BenchStats.verdict(base, {"value": 50.0, "spread": 5.0})

	assert_str(slower).is_equal("+25.0%, slower")
	assert_str(faster).is_equal("-50.0%, faster")
