extends GdUnitTestSuite


func test_starts_full_and_alive() -> void:
	var health := Health.new(10)

	assert_int(health.current).is_equal(10)
	assert_int(health.maximum).is_equal(10)
	assert_bool(health.is_dead()).is_false()


func test_damage_lowers_current_and_keeps_maximum() -> void:
	var health := Health.new(10)

	health.apply_damage(3)

	assert_int(health.current).is_equal(7)
	assert_int(health.maximum).is_equal(10)
	assert_bool(health.is_dead()).is_false()


func test_damage_equal_to_the_remaining_health_kills() -> void:
	var health := Health.new(10)

	health.apply_damage(10)

	assert_int(health.current).is_equal(0)
	assert_bool(health.is_dead()).is_true()


func test_damage_above_the_remaining_health_stops_at_zero() -> void:
	var health := Health.new(10)

	health.apply_damage(25)

	assert_int(health.current).is_equal(0)
	assert_bool(health.is_dead()).is_true()


func test_damage_of_zero_or_less_changes_nothing() -> void:
	var health := Health.new(10)
	health.apply_damage(4)

	health.apply_damage(0)
	health.apply_damage(-5)

	assert_int(health.current).is_equal(6)


func test_damage_after_death_changes_nothing() -> void:
	var health := Health.new(10)
	health.apply_damage(10)

	health.apply_damage(3)

	assert_int(health.current).is_equal(0)
	assert_bool(health.is_dead()).is_true()
