extends GdUnitTestSuite

## The area of the prototype; a whole fight needs no scene.
const BOUNDS := Rect2(-7.2, -7.2, 14.4, 14.4)
## One minute, far more than any fight takes.
const LIMIT := 60 * Simulation.TICKS_PER_SECOND


func test_a_fight_starts_undecided_with_the_enemy_hunting_the_hero() -> void:
	var simulation := Simulation.new(0, BOUNDS)
	var fight := Fight.new(simulation)

	simulation.step()

	assert_int(fight.result()).is_equal(Outcome.Result.ONGOING)
	assert_int(simulation.actor(fight.enemy_id).order_target).is_equal(fight.hero_id)
	assert_int(simulation.actor(fight.enemy_id).order).is_equal(SimActor.Order.ATTACK)


func test_a_hero_that_attacks_wins_the_whole_fight() -> void:
	var simulation := Simulation.new(0, BOUNDS)
	var fight := Fight.new(simulation)
	simulation.step([SimCommand.attack(fight.hero_id, fight.enemy_id)])

	_play(simulation, fight)

	assert_int(fight.result()).is_equal(Outcome.Result.WON)
	assert_bool(simulation.actor(fight.hero_id).health.is_dead()).is_false()


func test_a_hero_that_stands_still_loses_the_whole_fight() -> void:
	var simulation := Simulation.new(0, BOUNDS)
	var fight := Fight.new(simulation)

	_play(simulation, fight)

	assert_int(fight.result()).is_equal(Outcome.Result.LOST)
	assert_bool(simulation.actor(fight.enemy_id).health.is_dead()).is_false()


func test_a_restart_has_the_same_initial_state() -> void:
	var first := Simulation.new(0, BOUNDS)
	var fight := Fight.new(first)
	var initial := _state(first, fight)
	_play(first, fight)

	var second := Simulation.new(0, BOUNDS)

	assert_array(_state(second, Fight.new(second))).is_equal(initial)


func _play(simulation: Simulation, fight: Fight) -> void:
	while fight.result() == Outcome.Result.ONGOING and simulation.tick_count < LIMIT:
		simulation.step()


func _state(simulation: Simulation, fight: Fight) -> Array:
	var state := [simulation.tick_count, fight.result()]
	for id: int in [fight.hero_id, fight.enemy_id]:
		var actor := simulation.actor(id)
		state.append_array([id, actor.position, actor.health.current, actor.order])
	return state
