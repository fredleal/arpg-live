extends GdUnitTestSuite
## The frame times of the crowd scene: what is measured, when it ends and the text it gives.

const SECOND := 1_000_000


func test_the_first_second_is_not_measured() -> void:
	var times := CrowdTimes.new()
	times.add(0)
	times.add(SECOND)
	times.add(SECOND + 20_000)

	assert_int(times.count()).is_equal(1)


func test_it_ends_ten_seconds_after_the_first_frame_and_stays() -> void:
	var times := CrowdTimes.new()
	for second in 10:
		times.add(second * SECOND)
	assert_bool(times.is_done()).is_false()
	assert_int(times.seconds_left()).is_equal(1)

	times.add(10 * SECOND)
	times.add(11 * SECOND)

	assert_bool(times.is_done()).is_true()
	assert_int(times.seconds_left()).is_equal(0)
	assert_int(times.count()).is_equal(9)


func test_the_result_names_the_average_the_slowest_5_percent_and_the_slowest_frame() -> void:
	var times := CrowdTimes.new()
	var now := SECOND
	times.add(0)
	times.add(now)
	for frame in 100:
		now += 200_000 if frame < 6 else 100_000
		times.add(now)

	(
		assert_array(times.lines())
		. contains_exactly(
			[
				"Average: 107.1 ms (9 fps)",
				"Slowest 5%: 200.0 ms or more",
				"Slowest frame: 200.0 ms",
				"Frames: 84",
			]
		)
	)


func test_the_text_to_copy_has_the_crowd_the_times_the_screen_and_the_version() -> void:
	var times := CrowdTimes.new()
	for second in 11:
		times.add(second * SECOND)

	var text := times.text(200, Vector2i(720, 1280), "0.3.0 abc1234")

	assert_str(text).starts_with("Crowd: 200 enemies\nAverage: 1000.0 ms (1 fps)\n")
	assert_str(text).ends_with("Screen: 720x1280\nVersion: 0.3.0 abc1234")
