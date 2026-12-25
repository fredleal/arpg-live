extends GdUnitTestSuite
## Bodies do not overlap (`BodyRules`).

const RADIUS := 0.4
const LIMIT := 2 * RADIUS - BodyRules.OVERLAP

var _simulation: Simulation


func before_test() -> void:
	_simulation = Simulation.new(0, Rect2(-10, -10, 20, 20))


func test_hunters_surround_the_hero_and_never_overlap() -> void:
	var hero := _add(Vector2.ZERO, 0.0)
	for index in 5:
		var hunter := _add(Vector2(4 + index, 0), 4.0)
		_simulation.hunt(hunter, hero)

	for tick in 600:
		_simulation.step()
		assert_float(_closest()).is_greater_equal(LIMIT - 0.001)

	for actor in _simulation.actors().slice(1):
		assert_float(actor.position.length()).is_less_equal(1.501)


func test_without_a_body_hunters_stand_in_one_spot() -> void:
	var hero := _add(Vector2.ZERO, 0.0, 0.0)
	for index in 2:
		_simulation.hunt(_add(Vector2(4, 0), 4.0, 0.0), hero)

	for tick in 120:
		_simulation.step()

	assert_vector(_at(2)).is_equal(_at(3))


func test_a_new_and_a_teleported_actor_get_a_free_spot() -> void:
	_simulation = Simulation.new(0, Rect2(-10, -10, 20, 20), true)
	_add(Vector2.ZERO, 0.0)
	_add(Vector2.ZERO, 0.0)
	_add(Vector2(5, 5), 0.0)
	_simulation.step([SimCommand.teleport(3, Vector2.ZERO)])

	assert_float(_closest()).is_greater_equal(LIMIT - 0.001)
	assert_float(_at(3).length()).is_less(2.0)


func test_the_dead_do_not_block() -> void:
	_add(Vector2.ZERO, 6.0)
	_add(Vector2(2, 0), 0.0)
	_simulation.actor(2).health.apply_damage(1000)

	_walk(1, Vector2(4, 0), 60)

	assert_vector(_at(1)).is_equal_approx(Vector2(4, 0), Vector2.ONE * 0.001)


func test_a_move_onto_a_body_ends_beside_it() -> void:
	_add(Vector2.ZERO, 6.0)
	_add(Vector2(3, 0), 0.0)

	_walk(1, Vector2(3, 0), 120)

	assert_int(_simulation.actor(1).order).is_equal(SimActor.Order.NONE)
	assert_float(_closest()).is_greater_equal(LIMIT - 0.001)
	assert_float(_at(1).x).is_greater(1.9)


func test_two_walkers_pass_each_other_in_a_corridor() -> void:
	_corridor()
	_add(Vector2(0.5, 0.5), 3.0)
	_add(Vector2(7.5, 0.5), 3.0)
	var commands: Array[SimCommand] = [
		SimCommand.move(1, Vector2(7.5, 0.5)), SimCommand.move(2, Vector2(0.5, 0.5))
	]
	_simulation.step(commands)

	for tick in 600:
		_simulation.step()
		assert_float(_closest()).is_greater_equal(LIMIT - 0.001)

	assert_float(_at(1).x).is_greater(6.0)
	assert_float(_at(2).x).is_less(2.0)


func test_a_hunter_gets_past_an_idle_body_in_a_corridor() -> void:
	_corridor()
	var hero := _add(Vector2(7.5, 0.5), 0.0)
	_add(Vector2(4, 0.5), 0.0)
	_simulation.hunt(_add(Vector2(0.5, 0.5), 3.0), hero)

	for tick in 600:
		_simulation.step()

	assert_float(_at(3).distance_to(_at(1))).is_less_equal(1.501)


func test_a_walker_gets_past_a_body_in_a_corridor_that_bends() -> void:
	_simulation = Simulation.new(0, Rect2(0, 0, 12, 3))
	var rows: PackedStringArray = ["............", "###########.", "............"]
	_simulation.floor_map = FloorMap.new(Vector2i.ZERO, rows)
	_add(Vector2(0.5, 0.5), 3.0)
	_add(Vector2(6, 0.5), 0.0)

	_walk(1, Vector2(0.5, 2.5), 900)

	assert_vector(_at(1)).is_equal_approx(Vector2(0.5, 2.5), Vector2.ONE * 0.001)


func test_a_search_ends_beside_a_body_on_the_spot() -> void:
	var prey := _add(Vector2(-9, -9), 0.0)
	_add(Vector2(3, 0), 0.0)
	var id := _add(Vector2.ZERO, 3.0)
	_simulation.hunt(id, prey)
	var hunter := _simulation.actor(id)
	hunter.stats.detection = 2.0
	hunter.memory = SimActor.Memory.SEEKS
	hunter.seen_at = Vector2(3, 0)

	for tick in 120:
		_simulation.step()

	assert_int(hunter.memory).is_equal(SimActor.Memory.NONE)
	assert_int(hunter.order).is_equal(SimActor.Order.NONE)


func test_a_new_move_order_forgets_the_side_it_turned_to() -> void:
	_add(Vector2.ZERO, 0.0)
	_simulation.actor(1).turn = -2

	_simulation.step([SimCommand.move(1, Vector2(3, 0))])

	assert_int(_simulation.actor(1).turn).is_equal(0)


func test_an_archer_with_a_body_behind_it_shoots_instead_of_stepping_back() -> void:
	var prey := _add(Vector2.ZERO, 0.0)
	var archer := _add(Vector2(1, 0), 3.0)
	_add(Vector2(1.76, 0), 0.0)
	_simulation.actor(archer).stats.keep_distance = 3.0
	_simulation.actor(archer).stats.attack.damage = 1
	_simulation.hunt(archer, prey)

	for tick in 60:
		_simulation.step()

	assert_int(_simulation.actor(prey).health.current).is_less(100)


func _corridor() -> void:
	_simulation = Simulation.new(0, Rect2(0, 0, 8, 1))
	_simulation.floor_map = FloorMap.new(Vector2i.ZERO, ["........"])


func _add(at: Vector2, speed: float, radius: float = RADIUS) -> int:
	var stats := ActorStats.new()
	stats.speed = speed
	stats.body_radius = radius
	stats.max_health = 100
	stats.detection = 100.0
	stats.attack = AttackStats.new()
	stats.attack.reach = 1.5
	stats.attack.cooldown_ticks = 30
	return _simulation.add_actor(stats, at)


func _walk(actor: int, to: Vector2, ticks: int) -> void:
	_simulation.step([SimCommand.move(actor, to)])
	for tick in ticks:
		_simulation.step()


func _at(id: int) -> Vector2:
	return _simulation.actor(id).position


## The shortest distance between two living actors.
func _closest() -> float:
	var closest := INF
	var actors := _simulation.actors()
	for first in actors:
		for second in actors:
			if first.id < second.id and not (first.health.is_dead() or second.health.is_dead()):
				closest = minf(closest, first.position.distance_to(second.position))
	return closest
