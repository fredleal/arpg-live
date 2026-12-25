extends GdUnitTestSuite
## The life of a number over someone who was hit.

var _world: World
var _numbers: DamageNumbers


func before_test() -> void:
	_world = auto_free(World.new())
	_world.start(Rect2(-8, -8, 16, 16))
	_numbers = auto_free(DamageNumbers.new())
	_numbers.world = _world
	add_child(_numbers)


func test_a_number_rises_and_fades_and_is_gone_at_its_end() -> void:
	var last_height := DamageNumbers.height(0.0)
	for step in range(1, 11):
		assert_float(DamageNumbers.height(step / 10.0)).is_greater(last_height)
		last_height = DamageNumbers.height(step / 10.0)
	assert_float(DamageNumbers.opacity(0.0)).is_equal(1.0)
	assert_float(DamageNumbers.opacity(0.75)).is_equal_approx(0.5, 0.001)
	assert_float(DamageNumbers.opacity(1.0)).is_equal(0.0)

	_numbers.add(Vector2.ZERO, 5, false, false)
	for tick in DamageNumbers.TICKS - 1:
		_world.step()
	assert_int(_numbers.shown().size()).is_equal(1)
	_world.step()
	assert_array(_numbers.shown()).is_empty()


func test_a_number_stands_still_with_the_world() -> void:
	_numbers.add(Vector2.ZERO, 5, false, false)

	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(_numbers.progress(_numbers.shown()[0])).is_equal(0.0)


func test_past_the_limit_the_oldest_go_first() -> void:
	for amount in DamageNumbers.MOST + 3:
		_numbers.add(Vector2.ZERO, amount, false, false)

	assert_int(_numbers.shown().size()).is_equal(DamageNumbers.MOST)
	assert_str(_numbers.shown()[0].text).is_equal("3")
