extends GdUnitTestSuite


func _fighters(count: int) -> Simulation:
	var simulation := Simulation.new(0, Rect2(-5, -5, 10, 10))
	for index in count:
		simulation.add_actor(Fight.ENEMY_STATS, Vector2(index, 0))
	return simulation


func _kill(simulation: Simulation, id: int) -> void:
	simulation.actor(id).health.apply_damage(1000)


func test_the_hero_wins_only_when_every_other_actor_is_dead() -> void:
	var simulation := _fighters(3)
	_kill(simulation, 2)
	assert_int(Outcome.of(simulation, 1)).is_equal(Outcome.Result.ONGOING)

	_kill(simulation, 3)

	assert_int(Outcome.of(simulation, 1)).is_equal(Outcome.Result.WON)


func test_a_dead_hero_loses_even_with_no_one_left() -> void:
	var simulation := _fighters(2)
	_kill(simulation, 1)
	_kill(simulation, 2)

	assert_int(Outcome.of(simulation, 1)).is_equal(Outcome.Result.LOST)
