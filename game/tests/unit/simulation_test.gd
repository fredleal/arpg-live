extends GdUnitTestSuite

const BOUNDS := Rect2(-10, -10, 20, 20)


## 6 m/s is 0.1 m per tick.
func _stats() -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = 6.0
	stats.max_health = 10
	return stats


func _steps(simulation: Simulation, ticks: int) -> void:
	for i in ticks:
		simulation.step()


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


func test_a_dead_actor_does_nothing_and_takes_no_command() -> void:
	var simulation := Simulation.new(1, BOUNDS)
	var id := simulation.add_actor(_stats(), Vector2.ZERO)
	simulation.step([SimCommand.move(id, Vector2(5, 0))])
	var position := simulation.actor(id).position

	simulation.actor(id).health.apply_damage(10)
	simulation.step([SimCommand.move(id, Vector2(0, 5))])

	assert_vector(simulation.actor(id).position).is_equal(position)
	assert_vector(simulation.actor(id).order_point).is_equal(Vector2(5, 0))


func test_a_command_for_an_unknown_actor_is_ignored() -> void:
	var simulation := Simulation.new(1, BOUNDS)

	simulation.step([SimCommand.move(99, Vector2.ZERO)])

	assert_object(simulation.actor(99)).is_null()
	assert_array(simulation.events).is_empty()


func test_same_seed_and_commands_end_in_the_same_state() -> void:
	assert_array(_run()).is_equal(_run())


func _run() -> Array:
	var simulation := Simulation.new(7, BOUNDS)
	var hero := simulation.add_actor(_stats(), Vector2(-3, 1))
	var enemy := simulation.add_actor(_stats(), Vector2(4, -2))
	simulation.step([SimCommand.move(enemy, Vector2(2, 2)), SimCommand.move(hero, Vector2(1, 0))])
	_steps(simulation, 20)
	var state := [simulation.tick_count, simulation.rng.range_int(0, 1_000_000)]
	for id: int in [hero, enemy]:
		var actor := simulation.actor(id)
		state.append_array([actor.position, actor.health.current, actor.order])
	return state
