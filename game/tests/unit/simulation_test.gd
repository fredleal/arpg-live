extends GdUnitTestSuite

const BOUNDS := Rect2(-10, -10, 20, 20)


## 6 m/s is 0.1 m per tick.
func _stats(max_health := 10, damage := 4) -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = 6.0
	stats.max_health = max_health
	stats.attack = AttackStats.new()
	stats.attack.damage = damage
	stats.attack.reach = 1.0
	stats.attack.cooldown_ticks = 30
	return stats


func _steps(simulation: Simulation, ticks: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i in ticks:
		simulation.step()
		events.append_array(simulation.events)
	return events


func test_a_known_distance_takes_a_known_number_of_ticks() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var id := simulation.add_actor(_stats(), Vector2.ZERO)
	simulation.step([SimCommand.move(id, Vector2(3, 0))])
	_steps(simulation, 28)

	assert_bool(simulation.actor(id).position == Vector2(3, 0)).is_false()

	simulation.step()

	assert_int(simulation.tick_count).is_equal(30)
	assert_vector(simulation.actor(id).position).is_equal(Vector2(3, 0))
	assert_int(simulation.actor(id).order).is_equal(SimActor.Order.NONE)


func test_a_move_outside_the_bounds_ends_at_the_nearest_point_inside() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var id := simulation.add_actor(_stats(), Vector2(9, 0))

	simulation.step([SimCommand.move(id, Vector2(50, 0))])
	_steps(simulation, 20)

	assert_vector(simulation.actor(id).position).is_equal(Vector2(10, 0))
	assert_int(simulation.actor(id).order).is_equal(SimActor.Order.NONE)


func test_a_new_move_replaces_the_destination() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var id := simulation.add_actor(_stats(), Vector2.ZERO)
	simulation.step([SimCommand.move(id, Vector2(5, 0))])

	simulation.step([SimCommand.move(id, Vector2(0.1, 2))])
	_steps(simulation, 30)

	assert_vector(simulation.actor(id).position).is_equal(Vector2(0.1, 2))


func test_an_attacker_walks_into_reach_stops_and_hits() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var hero := simulation.add_actor(_stats(), Vector2.ZERO)
	var enemy := simulation.add_actor(_stats(), Vector2(3, 0))

	simulation.step([SimCommand.attack(hero, enemy)])
	var events := _steps(simulation, 24)

	assert_float(simulation.actor(hero).position.x).is_equal_approx(2.0, 0.001)
	assert_int(events.size()).is_equal(1)
	assert_int(events[0].kind).is_equal(SimEvent.Kind.HIT)
	assert_int(events[0].actor).is_equal(hero)
	assert_int(events[0].target).is_equal(enemy)
	assert_int(events[0].damage).is_equal(4)
	assert_int(simulation.actor(enemy).health.current).is_equal(6)


func test_hits_once_per_cooldown() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var hero := simulation.add_actor(_stats(), Vector2.ZERO)
	var enemy := simulation.add_actor(_stats(100), Vector2(1, 0))

	simulation.step([SimCommand.attack(hero, enemy)])
	var events := _steps(simulation, 89)

	# Ticks 31 and 61; the hit on tick 1 is not in `events`, and the next is on tick 91.
	assert_int(events.size()).is_equal(2)
	assert_int(simulation.actor(enemy).health.current).is_equal(100 - 3 * 4)


func test_death_is_listed_and_ends_the_orders_on_the_dead() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var hero := simulation.add_actor(_stats(10, 10), Vector2.ZERO)
	var enemy := simulation.add_actor(_stats(), Vector2(1, 0))
	var other := simulation.add_actor(_stats(), Vector2(-5, 0))

	simulation.step([SimCommand.attack(other, enemy), SimCommand.attack(hero, enemy)])

	assert_int(simulation.events.size()).is_equal(2)
	assert_int(simulation.events[1].kind).is_equal(SimEvent.Kind.DEATH)
	assert_int(simulation.events[1].actor).is_equal(enemy)
	assert_int(simulation.actor(hero).order).is_equal(SimActor.Order.NONE)
	assert_int(simulation.actor(other).order).is_equal(SimActor.Order.NONE)
	simulation.step()
	assert_array(simulation.events).is_empty()


func test_a_dead_actor_does_nothing_and_takes_no_command() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var hero := simulation.add_actor(_stats(10, 10), Vector2.ZERO)
	var enemy := simulation.add_actor(_stats(), Vector2(1, 0))

	# The hero is first, so the enemy dies before it can act.
	simulation.step([SimCommand.attack(hero, enemy), SimCommand.attack(enemy, hero)])
	simulation.step([SimCommand.move(enemy, Vector2(5, 0))])

	assert_int(simulation.actor(hero).health.current).is_equal(10)
	assert_vector(simulation.actor(enemy).position).is_equal(Vector2(1, 0))
	assert_int(simulation.actor(enemy).order).is_equal(SimActor.Order.NONE)


func test_an_actor_killed_from_outside_stops_walking() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var id := simulation.add_actor(_stats(), Vector2.ZERO)
	simulation.step([SimCommand.move(id, Vector2(5, 0))])
	var position := simulation.actor(id).position

	simulation.actor(id).health.apply_damage(10)
	simulation.step()

	assert_vector(simulation.actor(id).position).is_equal(position)


func test_commands_with_an_unknown_or_dead_actor_or_target_change_nothing() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var hero := simulation.add_actor(_stats(10, 10), Vector2.ZERO)
	var enemy := simulation.add_actor(_stats(), Vector2(1, 0))
	simulation.step([SimCommand.attack(hero, enemy)])

	simulation.step([SimCommand.move(hero, Vector2(0, 5))])
	(
		simulation
		. step(
			[
				SimCommand.attack(hero, enemy),
				SimCommand.attack(hero, 99),
				SimCommand.attack(hero, hero),
				SimCommand.move(99, Vector2.ZERO),
			]
		)
	)

	assert_int(simulation.actor(hero).order).is_equal(SimActor.Order.MOVE)
	assert_object(simulation.actor(99)).is_null()


func test_same_seed_and_commands_end_in_the_same_state() -> void:
	assert_array(_run()).is_equal(_run())


func _run() -> Array:
	var simulation := Simulation.new(7, BOUNDS)
	var hero := simulation.add_actor(_stats(), Vector2(-3, 1))
	var enemy := simulation.add_actor(_stats(), Vector2(4, -2))
	simulation.step([SimCommand.move(enemy, Vector2(2, 2)), SimCommand.attack(hero, enemy)])
	_steps(simulation, 200)
	var state := [simulation.tick_count, simulation.rng.range_int(0, 1_000_000)]
	for id: int in [hero, enemy]:
		var actor := simulation.actor(id)
		state.append_array([actor.position, actor.health.current, actor.order])
	return state


func test_the_targets_of_an_actor_are_the_others_that_are_alive() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var hero := simulation.add_actor(_stats(), Vector2.ZERO)
	var weak := simulation.add_actor(_stats(1), Vector2(0.5, 0))
	var other := simulation.add_actor(_stats(), Vector2(5, 5))
	assert_array(simulation.targets_of(hero)).contains_exactly(
		[simulation.actor(weak), simulation.actor(other)]
	)

	simulation.step([SimCommand.attack(hero, weak)])

	assert_array(simulation.targets_of(hero)).contains_exactly([simulation.actor(other)])
