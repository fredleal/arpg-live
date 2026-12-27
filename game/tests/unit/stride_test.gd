extends GdUnitTestSuite
## Attacking while walking: the hint that tells it, and the order of a player that only chooses.

const SWORD: Weapon = preload("res://features/weapons/sword.tres")


func test_the_hint_is_wanted_only_for_a_hero_that_attacks_on_the_move() -> void:
	var done := HintRules.bit(HintRules.Hint.WALK)
	var strider := _simulation().actor(1)
	var other := Simulation.new(1, Rect2(0, 0, 20, 20))
	var id := other.add_actor(Trial.HERO.duplicate(), Vector2(10, 10))

	assert_int(HintRules.wanted(done, strider, 5.0, true)).is_equal(HintRules.Hint.STRIDE)
	assert_int(HintRules.wanted(done, other.actor(id), 5.0, true)).is_equal(HintRules.Hint.ATTACK)


func test_the_hint_is_over_once_the_hero_hits_on_its_way() -> void:
	var simulation := _simulation()
	var progress := HintProgress.new()
	var stride := HintRules.bit(HintRules.Hint.STRIDE)
	assert_int(progress.done_by(simulation.actor(1)) & stride).is_equal(0)

	simulation.step([SimCommand.move(1, Vector2(5, 10))] as Array[SimCommand])

	assert_int(progress.done_by(simulation.actor(1)) & stride).is_equal(stride)


func test_an_attack_on_an_enemy_in_reach_leaves_the_walk() -> void:
	var simulation := _simulation()
	simulation.step([SimCommand.move(1, Vector2(5, 10))] as Array[SimCommand])

	simulation.step([SimCommand.attack(1, 2)] as Array[SimCommand])

	assert_int(simulation.actor(1).order).is_equal(SimActor.Order.MOVE)
	assert_int(simulation.actor(1).chosen).is_equal(2)
	assert_str(StateHash.text(Snapshot.restore(Snapshot.take(simulation)))).contains("chosen 1 2")


func test_choosing_an_enemy_on_the_way_ends_the_attack_hint() -> void:
	var simulation := _simulation()
	var progress := HintProgress.new()
	var attack := HintRules.bit(HintRules.Hint.ATTACK)
	simulation.step([SimCommand.move(1, Vector2(5, 10))] as Array[SimCommand])
	assert_int(progress.done_by(simulation.actor(1)) & attack).is_equal(0)

	simulation.step([SimCommand.attack(1, 2)] as Array[SimCommand])

	assert_int(progress.done_by(simulation.actor(1)) & attack).is_equal(attack)


## The hero of the prototype with the sword, next to an enemy that does nothing.
func _simulation() -> Simulation:
	var simulation := Simulation.new(1, Rect2(0, 0, 20, 20))
	simulation.add_actor(Trial._hero(ElementState.Element.FIRE, SWORD), Vector2(10, 10))
	simulation.add_actor(Trial.HERO.duplicate(), Vector2(11.5, 10))
	return simulation
