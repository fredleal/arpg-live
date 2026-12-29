extends GdUnitTestSuite
## What the phone test says about the frame times it measured.


func test_a_game_near_60_frames_a_second_is_smooth() -> void:
	assert_str(PhoneReport.verdict(_frames(16_700))).is_equal(PhoneReport.SMOOTH)


func test_a_game_near_45_frames_a_second_is_almost_smooth() -> void:
	assert_str(PhoneReport.verdict(_frames(22_000))).is_equal(PhoneReport.ALMOST)


func test_a_game_at_30_frames_a_second_is_not_smooth() -> void:
	assert_str(PhoneReport.verdict(_frames(33_300))).is_equal(PhoneReport.NOT_SMOOTH)


func test_many_slow_frames_keep_a_fast_average_from_being_smooth() -> void:
	var times := PackedFloat64Array()
	for index in 100:
		times.append(30_000 if index < 10 else 14_000)

	assert_str(PhoneReport.verdict(times)).is_equal(PhoneReport.ALMOST)


func test_the_numbers_are_the_frames_a_second_and_the_slowest_frames() -> void:
	var times := _frames(20_000)
	times[0] = 100_000

	var numbers := PhoneReport.numbers(times)

	assert_int(numbers["fps"]).is_equal(48)
	assert_float(numbers["p95"]).is_equal_approx(20.0, 0.01)
	assert_float(numbers["worst"]).is_equal_approx(100.0, 0.01)


func test_the_copied_text_has_the_times_the_screen_the_graphics_and_the_version() -> void:
	var text := PhoneReport.text(_frames(20_000), Vector2i(720, 1280), "Mali-G52", "0.3.0 abc1234")

	(
		assert_str(text)
		. is_equal(
			(
				"\n"
				. join(
					[
						"Phone test: almost smooth",
						"Frames per second: 50",
						"Slowest 5%: 20.0 ms or more",
						"Slowest frame: 20.0 ms",
						"Screen: 720x1280",
						"Graphics: Mali-G52",
						"Version: 0.3.0 abc1234",
					]
				)
			)
		)
	)


func _frames(usec: int) -> PackedFloat64Array:
	var times := PackedFloat64Array()
	times.resize(100)
	times.fill(usec)
	return times
