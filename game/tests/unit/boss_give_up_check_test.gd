extends GdUnitTestSuite
## The check of the robots on a boss that gives its attack up, with a state and events made up here.

var _simulation: Simulation
var _check: FightCheck


## A boss with a room and its prey in it. Only the check sees the hunt: no rules run.
func before_test() -> void:
	var stats: ActorStats = Fight.HERO_STATS.duplicate(true)
	stats.attack.prepare_ticks = 10
	stats.volley = stats.attack.duplicate()
	_simulation = Simulation.new(0, Rect2(-10, -10, 20, 20))
	_simulation.add_actor(stats, Vector2.ZERO)
	_simulation.add_actor(Fight.ENEMY_STATS, Vector2(1, 0))
	_simulation.keep_in(1, Rect2(-2, -2, 4, 4))
	_simulation.hunt(1, 2)
	_check = FightCheck.new(_simulation)


func test_a_boss_whose_prey_left_its_room_may_walk() -> void:
	_give_up()
	_simulation.actor(1).position += Vector2(0, 1)

	assert_dict(_after_tick([])).is_empty()


func test_a_hit_of_an_attack_that_was_given_up_is_caught() -> void:
	_give_up()
	var hit := SimEvent.new(SimEvent.Kind.HIT, 1, 2, 1)

	var expected := {"actor": 1, "rule": "hit after preparing"}
	assert_dict(_after_tick([hit])).is_equal(expected)


## The boss prepares, its prey leaves the room and comes back, up to the tick before the attack
## was due.
func _give_up() -> void:
	assert_dict(_after_tick([SimEvent.new(SimEvent.Kind.PREPARE, 1, 2)])).is_empty()
	_simulation.actor(2).position = Vector2(5, 0)
	assert_dict(_after_tick([])).is_empty()
	_simulation.actor(2).position = Vector2(1, 0)
	for tick in 8:
		assert_dict(_after_tick([])).is_empty()


func _after_tick(events: Array) -> Dictionary:
	_simulation.tick_count += 1
	_simulation.events.assign(events)
	return _check.after_tick()
