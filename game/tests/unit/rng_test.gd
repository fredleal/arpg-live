extends GdUnitTestSuite

var _rng: Rng


func before_test() -> void:
	_rng = Rng.new()


# Recorded from the generator before it became a plain class.
func test_seed_1234_gives_the_recorded_numbers() -> void:
	_rng.reseed(1234)

	assert_int(_rng.range_int(0, 1_000_000)).is_equal(17403)
	assert_int(_rng.range_int(0, 1_000_000)).is_equal(623297)
	assert_float(_rng.range_float(0.0, 1.0)).is_equal_approx(0.4516407549, 0.000001)


func test_same_seed_gives_the_same_sequence() -> void:
	_rng.reseed(1234)
	var first := _draw()
	_rng.reseed(1234)

	assert_array(_draw()).is_equal(first)


func test_different_seed_gives_another_sequence() -> void:
	_rng.reseed(1234)
	var first := _draw()
	_rng.reseed(4321)

	assert_array(_draw()).is_not_equal(first)


func test_sequence_does_not_depend_on_the_engine_global_seed() -> void:
	seed(1)
	_rng.reseed(1234)
	var first := _draw()
	seed(2)
	randi()
	_rng.reseed(1234)

	assert_array(_draw()).is_equal(first)


func test_draws_stay_in_range() -> void:
	_rng.reseed(1234)
	for i in 100:
		assert_int(_rng.range_int(-3, 3)).is_between(-3, 3)
		assert_float(_rng.range_float(0.5, 1.5)).is_between(0.5, 1.5)


func test_a_new_instance_starts_from_a_fixed_seed() -> void:
	assert_int(Rng.new().range_int(0, 1_000_000)).is_equal(Rng.new(0).range_int(0, 1_000_000))


func _draw() -> Array:
	var numbers := []
	for i in 10:
		numbers.append(_rng.range_int(0, 1_000_000))
		numbers.append(_rng.range_float(0.0, 1.0))
	return numbers


func test_a_weighted_pick_never_gives_a_weight_of_zero() -> void:
	var rng := Rng.new(1)
	var seen := {}

	for draw in 100:
		seen[rng.pick_weighted(PackedInt32Array([0, 3, 0, 1]))] = true

	assert_array(seen.keys()).contains_exactly_in_any_order([1, 3])
