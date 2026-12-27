extends GdUnitTestSuite
## The parts of elements that no scenario shows: the table of the game, what is written and read
## again, what the hash holds and why a command is ignored.

const TABLE := preload("res://features/elements/reactions.tres")


func test_the_table_has_a_reaction_for_each_pair_of_elements() -> void:
	var found: Array[Reaction.Effect] = []
	var elements := ElementState.Element.values().slice(1)
	for one: ElementState.Element in elements:
		for other: ElementState.Element in elements.slice(one - 1):
			found.append(TABLE.find(one, other).effect)
			assert_object(TABLE.find(other, one)).is_same(TABLE.find(one, other))
	assert_array(found).contains_exactly_in_any_order(Reaction.Effect.values())


func test_a_table_and_an_element_are_written_and_read_again() -> void:
	var check := DataCheck.new()
	var written := ReactionData.write(TABLE)
	assert_dict(ReactionData.write(ReactionData.read(written, check))).is_equal(written)
	var stats := ActorStats.new()
	stats.max_health = 1
	stats.attack = AttackStats.new()
	stats.attack.element = ElementState.Element.FIRE
	var data := ActorData.write(stats, Vector2.ZERO, 0)
	var read := ActorData.read_stats(data, "actor", check)
	assert_int(read.attack.element).is_equal(ElementState.Element.FIRE)
	assert_array(check.errors).is_empty()


func test_broken_reactions_are_refused() -> void:
	var entry := {"of": ["water", "ice"], "effect": "melt"}
	var data := {"mark_ticks": -1, "boss_limit_ticks": 1, "table": [entry]}
	var check := DataCheck.new()
	ReactionData.read(data, check)
	assert_int(check.errors.size()).is_equal(3)


func test_a_recording_keeps_the_table() -> void:
	var simulation := Simulation.new(1, Rect2(-5, -5, 10, 10))
	assert_bool(Recording.of_start(simulation).has("reactions")).is_false()
	simulation.reactions = TABLE
	assert_dict(Recording.of_start(simulation)["reactions"]).is_equal(ReactionData.write(TABLE))


func test_the_hash_holds_a_mark_until_it_runs_out() -> void:
	var simulation := _marked()
	assert_str(StateHash.text(simulation)).contains("mark 1 water 180\n")
	for tick in 180:
		simulation.step()
	assert_str(StateHash.text(simulation)).not_contains("mark")


func test_a_frozen_actor_cannot_dash_or_strike() -> void:
	var simulation := _marked()
	var freeze := TABLE.find(ElementState.Element.WATER, ElementState.Element.WATER)
	ElementRules.set_off(simulation, simulation.actor(1), simulation.actor(1), freeze)
	assert_str(StateHash.text(simulation)).contains("frozen 1 90\n")
	simulation.step([SimCommand.dash(1, Vector2.RIGHT)])
	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.HELD)


func _marked() -> Simulation:
	var simulation := Simulation.new(1, Rect2(-5, -5, 10, 10))
	simulation.reactions = TABLE
	var stats := ActorStats.new()
	stats.max_health = 10
	simulation.add_actor(stats, Vector2.ZERO)
	ElementRules.mark(simulation, simulation.actor(1), ElementState.Element.WATER)
	return simulation


func test_a_frozen_actor_still_obeys_the_developer() -> void:
	var simulation := _marked()
	simulation.allows_developer = true
	var freeze := TABLE.find(ElementState.Element.WATER, ElementState.Element.WATER)
	ElementRules.set_off(simulation, simulation.actor(1), simulation.actor(1), freeze)
	simulation.step([SimCommand.kill(1)])
	assert_bool(simulation.actor(1).health.is_dead()).is_true()


func test_a_burn_shorter_than_its_first_bite_never_bites() -> void:
	var simulation := _marked()
	var burn := Reaction.new()
	burn.effect = Reaction.Effect.BURN
	burn.ticks = 10
	burn.every_ticks = 20
	burn.damage = 4
	ElementRules.set_off(simulation, simulation.actor(1), simulation.actor(1), burn)
	for tick in 30:
		simulation.step()
	assert_int(simulation.actor(1).health.current).is_equal(10)
