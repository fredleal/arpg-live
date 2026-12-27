extends GdUnitTestSuite
## Where an aim goes (`AimRules`): the group near the direction, or else the nearest one.

const FAR := 8.0
const WIDE := 2.0


func test_without_a_direction_it_takes_the_centre_of_the_nearest_group() -> void:
	var run := _run([Vector2(3, 0), Vector2(3, 1), Vector2(-5, 0)])

	var at := AimRules.point(run, run.actor(1), Vector2.ZERO, FAR, WIDE)

	assert_vector(at).is_equal_approx(Vector2(3, 0.5), Vector2.ONE * 0.01)


func test_a_direction_takes_the_group_on_that_side_even_when_it_is_further() -> void:
	var run := _run([Vector2(3, 0), Vector2(-5, 0), Vector2(-5, 1)])

	var at := AimRules.point(run, run.actor(1), Vector2.LEFT, FAR, WIDE)

	assert_vector(at).is_equal_approx(Vector2(-5, 0.5), Vector2.ONE * 0.01)


func test_with_nothing_on_that_side_or_in_reach_there_is_no_point() -> void:
	var run := _run([Vector2(3, 0), Vector2(20, 20)])

	assert_vector(AimRules.point(run, run.actor(1), Vector2.UP, FAR, WIDE)).is_equal(Vector2.INF)
	assert_vector(AimRules.point(run, run.actor(1), Vector2.ZERO, 1.0, WIDE)).is_equal(Vector2.INF)


## A hero at the middle and an enemy at each place.
func _run(places: Array) -> Simulation:
	var run := Simulation.new(1, Rect2(-30, -30, 60, 60))
	run.add_actor(load("res://features/hero/hero.tres"), Vector2.ZERO)
	for place: Vector2 in places:
		run.add_actor(load("res://features/enemy/enemy.tres"), place)
	return run
