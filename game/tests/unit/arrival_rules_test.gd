extends GdUnitTestSuite
## The rules can add an enemy during a run.

const STATS: ActorStats = preload("res://features/enemy/enemy.tres")

var _simulation: Simulation
var _hero: int


func before_test() -> void:
	_simulation = Simulation.new(0, Rect2(-20, -20, 40, 40))
	_hero = _simulation.add_actor(STATS, Vector2.ZERO)


func test_an_enemy_first_acts_on_the_next_tick() -> void:
	_simulation.step()

	var id := ArrivalRules.arrive(_simulation, STATS, Vector2(3, 0), _hero)

	var arrived := _simulation.actor(id)
	assert_int(arrived.first_tick).is_equal(2)
	assert_vector(arrived.position).is_equal(Vector2(3, 0))
	_simulation.step()
	assert_float(arrived.position.x).is_less(3.0)


func test_an_enemy_added_in_the_middle_of_a_tick_waits() -> void:
	# A command is obeyed before the actors act, so the arrival is as early in a tick as can be.
	_simulation.tick_count = 1
	var id := ArrivalRules.arrive(_simulation, STATS, Vector2(3, 0), _hero)
	_simulation.tick_count = 0

	_simulation.step()

	assert_vector(_simulation.actor(id).position).is_equal(Vector2(3, 0))


func test_it_arrives_beside_a_body_that_is_in_the_way() -> void:
	var id := ArrivalRules.arrive(_simulation, STATS, Vector2.ZERO, _hero)

	var apart := BodyRules.apart(_simulation.actor(_hero), _simulation.actor(id))
	assert_float(_simulation.actor(id).position.length()).is_greater_equal(apart)


func test_without_room_no_enemy_arrives() -> void:
	_simulation = Simulation.new(0, Rect2(0, 0, 0.1, 0.1))
	var hero := _simulation.add_actor(STATS, Vector2.ZERO)

	var id := ArrivalRules.arrive(_simulation, STATS, Vector2.ZERO, hero)

	assert_int(id).is_equal(0)
	assert_array(_simulation.actors()).has_size(1)
