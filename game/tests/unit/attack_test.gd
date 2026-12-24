extends GdUnitTestSuite


func test_attack_stats_hold_damage_reach_and_cooldown() -> void:
	var stats := AttackStats.new()
	stats.damage = 5
	stats.reach = 1.5
	stats.cooldown_ticks = 30

	assert_int(stats.damage).is_equal(5)
	assert_float(stats.reach).is_equal(1.5)
	assert_int(stats.cooldown_ticks).is_equal(30)
