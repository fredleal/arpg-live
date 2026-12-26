extends GdUnitTestSuite
## The tick and the searches go only through the living. The dead are still found by id.

const STATS: ActorStats = preload("res://features/enemy/enemy.tres")

var _simulation: Simulation


func before_test() -> void:
	_simulation = Simulation.new(0, Rect2(-20, -20, 40, 40))


func test_the_dead_leave_the_living_and_stay_findable() -> void:
	var first := _simulation.add_actor(STATS, Vector2.ZERO)
	var second := _simulation.add_actor(STATS, Vector2(3, 0))

	_kill(first)

	assert_array(_simulation.near.living).contains_exactly([_simulation.actor(second)])
	assert_array(_simulation.actors()).has_size(2)
	assert_bool(_simulation.actor(first).health.is_dead()).is_true()


func test_near_bodies_leaves_out_the_dead() -> void:
	# Enough actors that the cells are looked up, and not every actor given.
	for index in 40:
		_simulation.add_actor(STATS, Vector2(index % 8, index / 8) * 2.0)

	_kill(1)

	var all := _simulation.near.around(Vector2.ZERO, 1.0e9)
	var close := _simulation.near.around(Vector2.ZERO, 0.0)
	assert_array(all).has_size(39).not_contains([_simulation.actor(1)])
	assert_array(close).not_contains([_simulation.actor(1)])


func test_a_dead_actor_that_is_moved_does_not_come_back() -> void:
	_simulation.add_actor(STATS, Vector2.ZERO)
	_kill(1)

	_simulation.actor(1).position = Vector2(5, 5)

	assert_array(_simulation.near.around(Vector2(5, 5), 1.0)).is_empty()


func _kill(id: int) -> void:
	var dead := _simulation.actor(id)
	dead.health.apply_damage(dead.health.current)
	_simulation.die(dead)
