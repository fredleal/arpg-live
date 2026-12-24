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


func test_an_actor_killed_from_outside_stops_walking() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var id := simulation.add_actor(_stats(), Vector2.ZERO)
	simulation.step([SimCommand.move(id, Vector2(5, 0))])
	var position := simulation.actor(id).position

	simulation.actor(id).health.apply_damage(10)
	simulation.step()

	assert_vector(simulation.actor(id).position).is_equal(position)


func test_an_actor_without_an_attack_ignores_an_attack_order() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var harmless := _stats()
	harmless.attack = null
	var id := simulation.add_actor(harmless, Vector2.ZERO)
	var target := simulation.add_actor(_stats(), Vector2(5, 0))
	simulation.step([SimCommand.move(id, Vector2(0, 5))])

	simulation.step([SimCommand.attack(id, target)])

	assert_int(simulation.actor(id).order).is_equal(SimActor.Order.MOVE)


func test_an_attack_left_at_zero_is_no_attack() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var harmless := _stats()
	harmless.attack = AttackStats.new()
	var id := simulation.add_actor(harmless, Vector2.ZERO)
	var target := simulation.add_actor(_stats(), Vector2(5, 0))

	simulation.step([SimCommand.attack(id, target)])

	assert_int(simulation.actor(id).order).is_equal(SimActor.Order.NONE)


func test_a_hunter_without_an_attack_gives_itself_no_order() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var harmless := _stats()
	harmless.attack = null
	harmless.detection = 10.0
	var id := simulation.add_actor(harmless, Vector2.ZERO)
	simulation.hunt(id, simulation.add_actor(_stats(), Vector2(5, 0)))

	simulation.step()

	assert_int(simulation.actor(id).order).is_equal(SimActor.Order.NONE)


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
