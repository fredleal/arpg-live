extends GdUnitTestSuite
## A walker that its room holds back does not end up inside a body because of it.


func test_a_step_that_the_room_cuts_short_does_not_go_into_a_body() -> void:
	var simulation := Simulation.new(1, Rect2(-10, -10, 20, 20))
	var walker := simulation.add_actor(_body(6.0), Vector2(0, -0.75))
	var other := simulation.add_actor(_body(0.0), Vector2.ZERO)
	simulation.keep_in(walker, Rect2(-5, -5, 5, 10))
	var commands: Array[SimCommand] = [SimCommand.move(walker, Vector2(6, -0.45))]
	for tick in 30:
		simulation.step(commands)
		commands = []
		var between := simulation.actor(walker).position.distance_to(
			simulation.actor(other).position
		)
		assert_float(between).is_greater_equal(0.75 - Simulation.ARRIVAL_TOLERANCE)


func _body(speed: float) -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = speed
	stats.max_health = 10
	stats.body_radius = 0.4
	return stats
