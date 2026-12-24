extends GdUnitTestSuite

const RNG_SCRIPT := preload("res://core/rng.gd")


func test_rng_is_an_autoload() -> void:
	var autoload: Node = get_tree().root.get_node("Rng")

	assert_object(autoload.get_script()).is_same(RNG_SCRIPT)


func test_same_seed_gives_the_same_sequence() -> void:
	Rng.reseed(1234)
	var first := _draw()
	Rng.reseed(1234)

	assert_array(_draw()).is_equal(first)


func test_different_seed_gives_another_sequence() -> void:
	Rng.reseed(1234)
	var first := _draw()
	Rng.reseed(4321)

	assert_array(_draw()).is_not_equal(first)


func test_sequence_does_not_depend_on_the_engine_global_seed() -> void:
	seed(1)
	Rng.reseed(1234)
	var first := _draw()
	seed(2)
	randi()
	Rng.reseed(1234)

	assert_array(_draw()).is_equal(first)


func test_draws_stay_in_range() -> void:
	Rng.reseed(1234)
	for i in 100:
		assert_int(Rng.range_int(-3, 3)).is_between(-3, 3)
		assert_float(Rng.range_float(0.5, 1.5)).is_between(0.5, 1.5)


func test_a_new_instance_starts_from_a_fixed_seed() -> void:
	var first: Node = auto_free(RNG_SCRIPT.new())
	var second: Node = auto_free(RNG_SCRIPT.new())

	assert_int(first.range_int(0, 1_000_000)).is_equal(second.range_int(0, 1_000_000))


func _draw() -> Array:
	var numbers := []
	for i in 10:
		numbers.append(Rng.range_int(0, 1_000_000))
		numbers.append(Rng.range_float(0.0, 1.0))
	return numbers
