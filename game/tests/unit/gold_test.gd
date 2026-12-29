extends GdUnitTestSuite
## Gold in a run: who drops it, how it is taken, what goes down the floors and into a recording.

const TABLE: GoldTable = preload("res://features/gold/gold.tres")


func test_the_boss_drops_gold_and_the_seed_decides_how_much() -> void:
	var amounts: Array[int] = []
	for seed_value in [1, 1, 2, 3, 4, 5]:
		amounts.append(_kill_the_boss(_entered(seed_value)))

	assert_int(amounts[0]).is_between(TABLE.boss_min, TABLE.boss_max)
	assert_int(amounts[1]).is_equal(amounts[0])
	assert_int(amounts.reduce(maxi, 0)).is_greater(amounts.reduce(mini, 1000))


func test_gold_is_taken_by_walking_over_it() -> void:
	var run := _entered(1)
	var amount := _kill_the_boss(run)
	var pile := run.gold.piles[-1]
	assert_int(run.gold.held).is_equal(0)

	run.actor(Outcome.HERO).position = pile.position
	run.step()

	assert_int(run.gold.held).is_equal(amount)
	assert_array(run.gold.piles).is_empty()


func test_an_opened_chest_spills_gold() -> void:
	var run := _entered(1)
	run.add_chest(
		run.actor(Outcome.HERO).position, [], load("res://features/chest/chest_drops.tres")
	)

	run.step([SimCommand.open(Outcome.HERO, run.chests.size())])

	assert_int(run.gold.held).is_between(TABLE.chest_min, TABLE.chest_max)


func test_the_gold_and_the_forged_weapon_go_down_the_floors() -> void:
	var descent := _descent(1)
	var run := _floor(descent, 2)
	run.gold.held = 40

	var brought := descent.go_down(run, Outcome.HERO)
	var below := _floor(descent, 2, brought)

	assert_int(below.gold.held).is_equal(40)
	var hero := below.actor(Outcome.HERO)
	assert_int(hero.damage(hero.attack)).is_equal(hero.attack.damage + 2 * TABLE.forge_damage)


func test_a_recording_and_a_snapshot_keep_the_gold() -> void:
	var run := _entered(1)
	run.gold.held = 7

	var check := DataCheck.new()
	var read := Recording.read(Recording.of_start(run).merged({"ticks": 0}), check).simulation

	assert_array(check.errors).is_empty()
	assert_str(StateHash.of(read)).is_equal(StateHash.of(run))
	assert_str(StateHash.of(Snapshot.restore(Snapshot.take(run)))).is_equal(StateHash.of(run))


func _descent(seed_value: int) -> Descent:
	var descent := Descent.new(seed_value, DungeonDescent.RULES, DungeonDescent.FLOORS)
	descent.gold = TABLE
	return descent


func _floor(descent: Descent, forge: int, brought: Array[Item] = []) -> Simulation:
	var dungeon := descent.dungeon()
	var run := Simulation.new(1, DungeonRun.bounds_of(dungeon))
	var hero_id := DungeonRun.fill(run, dungeon, descent.rules(), null)
	descent.forge = forge
	descent.enter(run, hero_id, brought)
	return run


func _entered(seed_value: int) -> Simulation:
	return _floor(_descent(seed_value), 0)


## Returns the gold of the pile that the guard of the exit leaves.
func _kill_the_boss(run: Simulation) -> int:
	if run.exit_guard == 0:
		run.exit_guard = 2
	var boss := run.actor(run.exit_guard)
	boss.health.apply_damage(boss.health.current)
	run.die(boss)
	return run.gold.piles[-1].amount
