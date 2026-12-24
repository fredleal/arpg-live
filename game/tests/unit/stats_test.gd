extends GdUnitTestSuite


func test_the_average_is_the_sum_over_the_count() -> void:
	assert_float(Stats.average(PackedFloat64Array([1, 2, 6]))).is_equal(3.0)


func test_the_95th_percentile_is_the_value_that_95_percent_do_not_exceed() -> void:
	var values := PackedFloat64Array()
	for value in range(100, 0, -1):
		values.append(value)

	assert_float(Stats.percentile_95(values)).is_equal(95.0)
	assert_float(Stats.percentile_95(PackedFloat64Array([7]))).is_equal(7.0)
