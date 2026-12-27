extends GdUnitTestSuite
## The looks of the chain and the spin, and how the robot counts whom they reach.

const SCENE := "res://tests/scenes/gather.tscn"


func test_the_scene_shows_the_blades_and_nobody_is_left() -> void:
	var runner := scene_runner(SCENE)
	await runner.simulate_frames(2)
	var effects: CombatEffects = runner.scene().get_node("CombatEffects")
	var world: World = runner.scene().get_node("World")

	effects.skills.refresh()
	assert_int(effects.skills.shown()).is_equal(1)
	for tick in 30:
		world.step()

	assert_int(world.simulation.near.living.size()).is_equal(1)


func test_the_tally_counts_each_enemy_of_a_spin_once() -> void:
	var tally := SkillTally.new(1)

	tally.add_tick(
		[SimEvent.new(SimEvent.Kind.SPIN, 1, 0, 1), SimEvent.new(SimEvent.Kind.HIT, 1, 2)]
	)
	tally.add_tick(
		[SimEvent.new(SimEvent.Kind.SPIN, 1, 0, 2), SimEvent.new(SimEvent.Kind.HIT, 1, 2)]
	)
	tally.add_tick([SimEvent.new(SimEvent.Kind.CHAIN, 1), SimEvent.new(SimEvent.Kind.YANK, 1, 2)])

	var spin: Dictionary = tally.summary()["spin"]
	assert_dict(spin).is_equal({"uses": 1, "enemies": 1, "enemies_per_use": 1.0})
	assert_int(tally.counts["chain"]["enemies"]).is_equal(1)
