extends GdUnitTestSuite

## The second ability of a weapon (`QuickRules`): when it is ignored, its cooldown and its hash.

const TABLE: ReactionTable = preload("res://features/elements/reactions.tres")


func test_it_has_its_own_cooldown_and_leaves_the_strong_attack_ready() -> void:
	var run := _run()
	run.step([SimCommand.quick(1)])
	assert_int(run.actor(1).quick_ready).is_equal(91)
	assert_str(CommandRules.why_ignored(run, SimCommand.quick(1))).is_equal(
		CommandRules.QUICK_NOT_READY
	)
	assert_int(run.actor(1).blow_ready).is_equal(0)


func test_without_an_enemy_in_reach_it_costs_nothing() -> void:
	var run := _run()
	run.actor(2).position = Vector2(8, 0)
	run.step([SimCommand.quick(1)])
	assert_str(run.ignored[0]["reason"]).is_equal(CommandRules.NO_AIM)
	assert_int(run.actor(1).quick_ready).is_equal(0)


func test_a_held_or_blind_hero_cannot_use_it() -> void:
	var run := _run()
	run.actor(1).elements.frozen_until = 100
	assert_str(CommandRules.why_ignored(run, SimCommand.quick(1))).is_equal(CommandRules.HELD)
	run.actor(1).elements.frozen_until = 0
	run.actor(1).elements.blind_until = 100
	assert_str(CommandRules.why_ignored(run, SimCommand.quick(1))).is_equal(CommandRules.BLIND)


func test_a_boss_is_not_pushed() -> void:
	var run := _run()
	var boss := run.actor(2)
	boss.stats.volley = AttackStats.new()
	run.step([SimCommand.quick(1)])
	assert_vector(boss.position).is_equal(Vector2(1, 0))


func test_the_hash_tells_the_cooldown_and_the_break() -> void:
	var run := _run()
	assert_str(StateHash.text(run)).not_contains("quick")
	run.step([SimCommand.quick(1)])
	assert_str(StateHash.text(run)).contains("quick 1 91\n")
	run.actor(2).elements.frozen_until = 1
	assert_str(StateHash.text(run)).contains("steady 2 %d\n" % (1 + TABLE.hold_break_ticks))


## A hero with a cone that pushes, and one enemy a meter away.
func _run() -> Simulation:
	var run := Simulation.new(1, Rect2(-10, -10, 20, 20))
	run.reactions = TABLE
	var hero := _stats(1)
	hero.quick = AttackStats.new()
	hero.quick.damage = 1
	hero.quick.reach = 2.0
	hero.quick.cooldown_ticks = 90
	hero.quick.arc_degrees = 120
	hero.quick.push = 1.0
	run.add_actor(hero, Vector2.ZERO)
	run.add_actor(_stats(2), Vector2(1, 0))
	return run


func _stats(side: int) -> ActorStats:
	var stats := ActorStats.new()
	stats.max_health = 100
	stats.side = side
	return stats
