extends GdUnitTestSuite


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


func test_the_report_lists_the_times_of_each_size_that_are_noise() -> void:
	var still := {"value": 100.0, "spread": 4.0}
	var base := {"2": {"average": still, "p95": still}}
	var current := {
		"2": {"average": {"value": 103.0, "spread": 1.0}, "p95": {"value": 125.0, "spread": 1.0}},
		"50 walled": {"average": still, "p95": still},
	}

	var noise := BenchReport.noise(base, current)

	assert_dict(noise).is_equal({"2": ["average"]})
