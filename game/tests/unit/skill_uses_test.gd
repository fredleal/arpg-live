extends GdUnitTestSuite
## The table of the robots counts every use of a skill, with a cooldown or filled by defeats (#420).


func _hero() -> SimActor:
	var simulation := Simulation.new(1, Rect2(-10, -10, 20, 20))
	return simulation.actor(simulation.add_actor(DungeonRun.HERO_STATS, Vector2.ZERO))


func test_a_wait_that_grows_is_a_use() -> void:
	var hero := _hero()
	var uses := SkillUses.new()
	uses.add_tick(hero, 1)

	hero.ready_at[hero.stats.skills[0].command_name()] = 100
	uses.add_tick(hero, 2)
	uses.add_tick(hero, 3)

	assert_int(uses.count).is_equal(1)


func test_a_charge_that_is_spent_is_a_use() -> void:
	var hero := _hero()
	var uses := SkillUses.new()
	hero.filled = 8
	uses.add_tick(hero, 1)

	hero.filled = 0
	uses.add_tick(hero, 2)

	assert_int(uses.count).is_equal(1)


func test_a_new_floor_starts_with_nothing_spent() -> void:
	var hero := _hero()
	var uses := SkillUses.new()
	hero.filled = 8
	uses.add_tick(hero, 500)

	hero.filled = 0
	uses.add_tick(hero, 1)

	assert_int(uses.count).is_equal(0)
