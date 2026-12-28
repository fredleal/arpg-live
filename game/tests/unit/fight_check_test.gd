extends GdUnitTestSuite
## Each check of the robots, on a state broken on purpose.

var _simulation: Simulation
var _check: FightCheck


## Two actors 5 m apart, out of reach of each other.
func before_test() -> void:
	_simulation = Simulation.new(0, Rect2(-10, -10, 20, 20))
	_simulation.add_actor(Fight.HERO_STATS, Vector2.ZERO)
	_simulation.add_actor(Fight.ENEMY_STATS, Vector2(5, 0))
	_check = FightCheck.new(_simulation)


func test_an_untouched_fight_passes() -> void:
	_simulation.step()

	assert_dict(_check.after_tick()).is_empty()


func test_health_outside_its_range_is_caught() -> void:
	_simulation.step()
	_simulation.actor(2).health._current = 31

	assert_dict(_check.after_tick()).is_equal({"actor": 2, "rule": "health in range"})


func test_a_position_that_is_not_a_number_or_outside_the_room_is_caught() -> void:
	for broken: Vector2 in [Vector2(NAN, 0), Vector2(INF, 0), Vector2(10.5, 0)]:
		before_test()
		_simulation.step()
		_simulation.actor(1).position = broken

		assert_dict(_check.after_tick()).is_equal({"actor": 1, "rule": "position in room"})


func test_a_dead_actor_that_moves_is_caught() -> void:
	_simulation.actor(2).health.apply_damage(1000)
	_simulation.step()
	_simulation.events = [SimEvent.new(SimEvent.Kind.DEATH, 2)]
	assert_dict(_check.after_tick()).is_empty()

	_simulation.step()
	_simulation.actor(2).position += Vector2.ONE

	assert_dict(_check.after_tick()).is_equal({"actor": 2, "rule": "the dead do not move"})


func test_a_hit_by_or_on_the_dead_is_caught() -> void:
	for pair: Array in [[2, 1], [1, 2]]:
		before_test()
		_simulation.actor(2).health.apply_damage(1000)
		_simulation.step()
		_simulation.events = [SimEvent.new(SimEvent.Kind.DEATH, 2), _hit(pair[0], pair[1])]

		assert_str(_check.after_tick()["rule"]).is_equal("the dead do not hit or get hit")


func test_a_hit_beyond_reach_is_caught() -> void:
	_simulation.step()
	_simulation.events = [_hit(1, 2)]

	assert_dict(_check.after_tick()).is_equal({"actor": 1, "rule": "hit within reach"})


func test_a_hit_that_a_trade_follows_in_the_same_tick_passes() -> void:
	_simulation.step()
	# It hit from beside the target, and then another walker traded places with it.
	_simulation.events = [_hit(1, 2), SimEvent.new(SimEvent.Kind.SWAP, 1, 2)]

	assert_dict(_check.after_tick()).is_empty()


func test_a_hit_before_the_cooldown_is_over_is_caught() -> void:
	_simulation.actor(2).position = Vector2(1, 0)
	_check = FightCheck.new(_simulation)
	for tick in 2:
		_simulation.step()
		_simulation.events = [_hit(1, 2)]
		var expected := {} if tick == 0 else {"actor": 1, "rule": "hit after cooldown"}

		assert_dict(_check.after_tick()).is_equal(expected)


func test_a_death_reported_twice_or_not_at_all_is_caught() -> void:
	var death := SimEvent.new(SimEvent.Kind.DEATH, 2)
	for events: Array in [[], [death, death]]:
		before_test()
		_simulation.actor(2).health.apply_damage(1000)
		_simulation.step()
		_simulation.events.assign(events)

		assert_dict(_check.after_tick()).is_equal({"actor": 2, "rule": "death reported once"})


func test_a_preparing_attacker_that_moves_is_caught() -> void:
	_simulation.actor(1).stats = Fight.HERO_STATS.duplicate(true)
	_simulation.actor(1).stats.attack.prepare_ticks = 10
	_simulation.step()
	_simulation.events = [SimEvent.new(SimEvent.Kind.PREPARE, 1, 2)]
	assert_dict(_check.after_tick()).is_empty()

	_simulation.step()
	_simulation.actor(1).position += Vector2.ONE

	var expected := {"actor": 1, "rule": "a preparing attacker does not move"}
	assert_dict(_check.after_tick()).is_equal(expected)


func test_a_prepared_attack_that_hits_early_is_caught() -> void:
	_simulation.actor(1).stats = Fight.HERO_STATS.duplicate(true)
	_simulation.actor(1).stats.attack.prepare_ticks = 10
	_simulation.actor(2).position = Vector2(1, 0)
	_check = FightCheck.new(_simulation)
	_simulation.step()
	_simulation.events = [_hit(1, 2)]

	assert_dict(_check.after_tick()).is_equal({"actor": 1, "rule": "hit after preparing"})


func test_a_step_into_a_body_is_caught() -> void:
	_simulation.step()
	_simulation.actor(2).position = Vector2(0.2, 0)

	assert_dict(_check.after_tick()).is_equal({"actor": 1, "rule": "bodies do not overlap"})


## An arrow hits when it arrives: from afar, soon after another one, even once its archer is dead.
func test_an_arrow_hit_is_not_checked_like_a_blow() -> void:
	_simulation.actor(1).stats = Fight.HERO_STATS.duplicate(true)
	_simulation.actor(1).stats.attack.arrow_speed = 10.0
	for tick in 2:
		_simulation.step()
		_simulation.events = [_hit(1, 2)]

		assert_dict(_check.after_tick()).is_empty()

	_simulation.actor(1).health.apply_damage(1000)
	_simulation.step()
	_simulation.events = [SimEvent.new(SimEvent.Kind.DEATH, 1)]
	assert_dict(_check.after_tick()).is_empty()
	_simulation.step()
	_simulation.events = [_hit(1, 2)]
	assert_dict(_check.after_tick()).is_empty()


func _hit(actor: int, target: int) -> SimEvent:
	return SimEvent.new(SimEvent.Kind.HIT, actor, target, 1)


func test_a_volley_is_checked_with_its_own_preparation() -> void:
	_boss(Vector2(5, 0))
	_simulation.step()
	_simulation.events = [SimEvent.new(SimEvent.Kind.PREPARE, 1, 2)]
	assert_dict(_check.after_tick()).is_empty()

	_simulation.step()
	_simulation.actor(1).position += Vector2(0, 1)

	var expected := {"actor": 1, "rule": "a preparing attacker does not move"}
	assert_dict(_check.after_tick()).is_equal(expected)


func test_a_hit_of_an_arrow_of_a_volley_is_not_checked_like_a_blow() -> void:
	_boss(Vector2(5, 0))
	var boss := _simulation.actor(1)
	_simulation.arrows = [Arrow.new(1, boss.stats.volley, Vector2.ZERO, Vector2(8, 0))]
	_check = FightCheck.new(_simulation)
	_simulation.step()
	_simulation.arrows = []
	_simulation.events = [_hit(1, 2)]

	assert_dict(_check.after_tick()).is_empty()


func test_a_slam_of_a_boss_beyond_reach_is_caught() -> void:
	_boss(Vector2(5, 0))
	_simulation.actor(1).attack = _simulation.actor(1).stats.attack
	_simulation.step()
	_simulation.events = [_hit(1, 2)]

	assert_dict(_check.after_tick()).is_equal({"actor": 1, "rule": "hit within reach"})


## Actor 1 gets a second attack, which shoots, and is using it. `prey` is where actor 2 stands.
func _boss(prey: Vector2) -> void:
	var stats: ActorStats = Fight.HERO_STATS.duplicate(true)
	stats.volley = stats.attack.duplicate()
	stats.volley.prepare_ticks = 10
	stats.volley.arrow_speed = 10.0
	stats.volley.reach = 8.0
	var boss := _simulation.actor(1)
	boss.stats = stats
	boss.attack = stats.volley
	_simulation.actor(2).position = prey
	_check = FightCheck.new(_simulation)
