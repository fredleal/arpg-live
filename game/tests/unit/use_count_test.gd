extends GdUnitTestSuite
## `UseCount` counts the skills the hero used, from the waits and the charge of the hero.

const HERO: ActorStats = preload("res://features/hero/hero.tres")


func test_it_counts_a_wait_that_grew() -> void:
	var simulation := _simulation()
	var count := UseCount.new(1)
	simulation.tick_count = 1
	count.add_tick(simulation)
	var skill: CommandAbility = simulation.actor(1).stats.skills[0]
	simulation.actor(1).ready_at[skill.command_name()] = 90

	simulation.tick_count = 2
	count.add_tick(simulation)
	simulation.tick_count = 3
	count.add_tick(simulation)

	assert_int(count.uses).is_equal(1)


func test_it_counts_a_spent_charge_of_a_skill_that_fills_with_kills() -> void:
	var simulation := _simulation()
	var count := UseCount.new(1)
	simulation.actor(1).filled = 25
	simulation.tick_count = 1
	count.add_tick(simulation)

	simulation.actor(1).filled = 0
	simulation.tick_count = 2
	count.add_tick(simulation)
	simulation.actor(1).filled = 1
	simulation.tick_count = 3
	count.add_tick(simulation)

	assert_int(count.uses).is_equal(1)


func _simulation() -> Simulation:
	var simulation := Simulation.new(1, Rect2(0, 0, 640, 360))
	simulation.add_actor(HERO, Vector2(100, 100))
	return simulation
