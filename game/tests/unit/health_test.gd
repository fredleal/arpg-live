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


func test_a_heal_gives_back_only_what_was_lost() -> void:
	var health := Health.new(10)
	health.apply_damage(5)

	assert_int(health.heal(3)).is_equal(3)
	assert_int(health.current).is_equal(8)
	assert_int(health.heal(3)).is_equal(2)
	assert_int(health.current).is_equal(10)


func test_a_heal_does_not_bring_back_the_dead() -> void:
	var health := Health.new(10)
	health.apply_damage(10)

	assert_int(health.heal(3)).is_equal(0)
	assert_bool(health.is_dead()).is_true()


func test_damage_after_death_changes_nothing() -> void:
	var health := Health.new(10)
	health.apply_damage(10)

	health.apply_damage(3)

	assert_int(health.current).is_equal(0)
	assert_bool(health.is_dead()).is_true()
