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


## Sight may cut a corner of a wall by less than a millimeter, where nobody may stand.
func test_a_pull_never_ends_inside_the_corner_of_a_wall() -> void:
	var simulation := Simulation.new(1, Rect2(0, 0, 3, 3))
	simulation.floor_map = FloorMap.new(Vector2i.ZERO, PackedStringArray(["...", ".#.", "..."]))
	var from := Vector2(0.3003, 0.3003)

	# The tenth of its thirty points is just inside the wall, and the next one is out of sight.
	var at := ChainRules.stopped(simulation, from, Vector2(2.4003, 2.4003))

	assert_bool(simulation.sees(from, Vector2(1.0003, 1.0003))).is_true()
	assert_float(at.x).is_greater(0.8)
	assert_bool(simulation.floor_map.is_floor(at)).is_true()
