extends GdUnitTestSuite


func test_attack_stats_hold_damage_reach_and_cooldown() -> void:
	var stats := AttackStats.new()
	stats.damage = 5
	stats.reach = 1.5
	stats.cooldown_ticks = 30

	assert_int(stats.damage).is_equal(5)
	assert_float(stats.reach).is_equal(1.5)
	assert_int(stats.cooldown_ticks).is_equal(30)


func test_target_at_exact_reach_can_be_hit() -> void:
	assert_bool(AttackRules.is_in_reach(Vector3.ZERO, Vector3(1.5, 0, 0), 1.5)).is_true()


func test_exact_reach_survives_vector_rounding() -> void:
	# Vector3 is less precise than float: this distance measures 1.10000002.
	assert_bool(AttackRules.is_in_reach(Vector3.ZERO, Vector3(1.1, 0, 0), 1.1)).is_true()


func test_target_just_beyond_reach_cannot_be_hit() -> void:
	assert_bool(AttackRules.is_in_reach(Vector3.ZERO, Vector3(1.501, 0, 0), 1.5)).is_false()


func test_reach_is_a_distance_in_every_direction() -> void:
	var from := Vector3(1, 0, 1)

	assert_bool(AttackRules.is_in_reach(from, Vector3(-2, 0, -3), 5.0)).is_true()
	assert_bool(AttackRules.is_in_reach(from, Vector3(-2, 0, -3), 4.9)).is_false()


func test_cooldown_is_still_running_on_its_last_tick() -> void:
	assert_bool(AttackRules.is_cooldown_over(100, 129, 30)).is_false()


func test_cooldown_ends_after_its_last_tick() -> void:
	assert_bool(AttackRules.is_cooldown_over(100, 130, 30)).is_true()
	assert_bool(AttackRules.is_cooldown_over(100, 500, 30)).is_true()
