extends GdUnitTestSuite

const BOUNDS := Rect2(-20, -20, 40, 40)
const DETECTION := 5.0


## 6 m/s is 0.1 m per tick.
func _stats(max_health := 100, damage := 4) -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = 6.0
	stats.max_health = max_health
	stats.detection = DETECTION
	stats.attack = AttackStats.new()
	stats.attack.damage = damage
	stats.attack.reach = 1.0
	stats.attack.cooldown_ticks = 30
	return stats


## A hunter at the origin (id 1) and a still target (id 2).
func _hunt(target_at: Vector2, target_health := 100) -> Simulation:
	var simulation := Simulation.new(1, BOUNDS)
	var hunter := simulation.add_actor(_stats(), Vector2.ZERO)
	var target := simulation.add_actor(_stats(target_health), target_at)
	simulation.hunt(hunter, target)
	return simulation


func _hits(simulation: Simulation, ticks: int) -> int:
	var hits := 0
	for i in ticks:
		simulation.step()
		for event: SimEvent in simulation.events:
			if event.kind == SimEvent.Kind.HIT:
				hits += 1
	return hits


func test_a_target_beyond_the_detection_distance_is_ignored() -> void:
	var simulation := _hunt(Vector2(5.1, 0))

	simulation.step()

	assert_int(simulation.actor(1).order).is_equal(SimActor.Order.NONE)
	assert_vector(simulation.actor(1).position).is_equal(Vector2.ZERO)


func test_a_target_at_the_detection_distance_is_attacked() -> void:
	var simulation := _hunt(Vector2(DETECTION, 0))

	simulation.step()

	assert_int(simulation.actor(1).order).is_equal(SimActor.Order.ATTACK)
	assert_int(simulation.actor(1).order_target).is_equal(2)
	assert_vector(simulation.actor(1).position).is_equal_approx(
		Vector2(0.1, 0), Vector2(0.001, 0.001)
	)


func test_an_idle_hunter_wakes_up_when_the_target_comes_close() -> void:
	var simulation := _hunt(Vector2(5.5, 0))
	simulation.step()

	simulation.step([SimCommand.move(2, Vector2(4, 0))])
	_hits(simulation, 10)

	assert_int(simulation.actor(1).order).is_equal(SimActor.Order.ATTACK)


func test_a_target_that_gets_away_leaves_the_hunter_idle() -> void:
	var simulation := _hunt(Vector2(4, 0))
	simulation.step()
	simulation.actor(2).position = Vector2(15, 0)
	var stopped_at := simulation.actor(1).position

	simulation.step()

	assert_int(simulation.actor(1).order).is_equal(SimActor.Order.NONE)
	assert_vector(simulation.actor(1).position).is_equal(stopped_at)


func test_a_dead_target_leaves_the_hunter_idle() -> void:
	var simulation := _hunt(Vector2(1, 0), 4)

	var hits := _hits(simulation, 100)

	assert_int(hits).is_equal(1)
	assert_int(simulation.actor(1).order).is_equal(SimActor.Order.NONE)


func test_hits_in_a_known_number_of_ticks() -> void:
	# 3 m away with 1 m of reach: in reach on tick 20, then one hit every 30 ticks.
	var simulation := _hunt(Vector2(3, 0))

	assert_int(_hits(simulation, 19)).is_equal(0)
	assert_int(_hits(simulation, 61)).is_equal(3)
	assert_int(simulation.actor(2).health.current).is_equal(88)


func test_a_dead_hunter_does_nothing() -> void:
	var simulation := _hunt(Vector2(3, 0))
	simulation.actor(1).health.apply_damage(100)

	assert_int(_hits(simulation, 60)).is_equal(0)
	assert_int(simulation.actor(1).order).is_equal(SimActor.Order.NONE)
	assert_vector(simulation.actor(1).position).is_equal(Vector2.ZERO)


func test_a_player_command_does_not_change_what_a_hunter_does() -> void:
	var simulation := _hunt(Vector2(3, 0))

	simulation.step([SimCommand.move(1, Vector2(-3, 0))])

	assert_int(simulation.actor(1).order).is_equal(SimActor.Order.ATTACK)
