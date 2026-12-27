extends GdUnitTestSuite

## Power-ups: the offer, the choice and what each of the cards does.

const DECK := "res://features/power_ups/power_ups.tres"
const REACTIONS := "res://features/elements/reactions.tres"
const HERO := 1


func test_an_offer_has_three_different_cards_and_the_run_stands_still() -> void:
	var simulation := _run(7)
	simulation.step()
	var offered := simulation.power_ups.offered.duplicate()
	simulation.step([SimCommand.move(HERO, Vector2(3, 0))])

	assert_array(offered).has_size(3)
	assert_bool(offered[0] != offered[1] and offered[1] != offered[2]).is_true()
	assert_bool(offered[0] != offered[2]).is_true()
	assert_int(simulation.tick_count).is_equal(1)
	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.CHOOSING)


func test_a_card_that_was_not_offered_is_ignored() -> void:
	var simulation := _run(7)
	simulation.step()
	var other := 1
	while simulation.power_ups.offered.has(other):
		other += 1
	simulation.step([SimCommand.choose(HERO, other)])

	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.NOT_OFFERED)
	assert_array(simulation.power_ups.taken).is_empty()


func test_a_choice_is_taken_and_the_run_goes_on() -> void:
	var simulation := _run(7)
	simulation.step()
	var picked: int = simulation.power_ups.offered[1]
	simulation.step([SimCommand.choose(HERO, picked)])

	assert_array(simulation.power_ups.taken).contains_exactly([picked])
	assert_array(simulation.power_ups.offered).is_empty()
	assert_int(simulation.tick_count).is_equal(2)


func test_the_same_seed_gives_the_same_offer_and_hash() -> void:
	var one := _run(3)
	var two := _run(3)
	one.step()
	two.step()

	assert_array(one.power_ups.offered).is_equal(two.power_ups.offered)
	assert_str(StateHash.of(one)).is_equal(StateHash.of(two))


func test_a_run_that_is_over_offers_nothing() -> void:
	var simulation := _run(7)
	simulation.actor(HERO).health.apply_damage(1000)
	simulation.step()

	assert_array(simulation.power_ups.offered).is_empty()


func test_the_numbers_go_through_modifiers() -> void:
	var simulation := _run(7)
	_take(simulation, "might")
	_take(simulation, "vigor")
	var hero := simulation.actor(HERO)

	assert_int(hero.damage(hero.attack)).is_equal(15)
	assert_int(hero.health.maximum).is_equal(140)


func test_kindle_turns_the_marks_of_the_companion_into_fire() -> void:
	var simulation := _run(7)
	_take(simulation, "kindle")
	StrikeRules.strike(simulation, simulation.actor(2), simulation.actor(3))

	assert_int(simulation.actor(3).elements.mark).is_equal(ElementState.Element.FIRE)


func test_twin_makes_the_companion_hit_a_second_enemy() -> void:
	var simulation := _run(7)
	_take(simulation, "twin")
	StrikeRules.strike(simulation, simulation.actor(2), simulation.actor(3))

	assert_int(simulation.actor(4).health.current).is_less(100)


func test_the_hero_does_not_hit_twice_with_twin() -> void:
	var simulation := _run(7)
	_take(simulation, "twin")
	StrikeRules.strike(simulation, simulation.actor(HERO), simulation.actor(3))

	assert_int(simulation.actor(4).health.current).is_equal(100)


func test_spread_sets_the_reaction_off_on_a_second_enemy() -> void:
	var simulation := _run(7)
	_take(simulation, "spread")
	var hero := simulation.actor(HERO)
	ElementRules.mark(simulation, simulation.actor(3), ElementState.Element.WATER)
	BlowRules.begin(simulation, hero, SimCommand.blow(HERO))
	hero.blow_strike = simulation.tick_count
	BlowRules.finish(simulation, hero)

	assert_bool(ElementRules.is_held(simulation, simulation.actor(4))).is_true()


func test_a_dash_leaves_the_element_of_the_companion() -> void:
	var simulation := _run(7)
	_take(simulation, "trail")
	simulation.step([SimCommand.dash(HERO, Vector2.RIGHT)])
	for tick in 12:
		simulation.step()

	assert_int(simulation.actor(3).elements.mark).is_equal(ElementState.Element.WATER)


func test_a_recorded_choice_replays_to_the_same_hash() -> void:
	var simulation := _run(5)
	var data := Recording.of_start(simulation)
	simulation.step()
	var picked: int = simulation.power_ups.offered[0]
	var command := SimCommand.choose(HERO, picked)
	simulation.step([command])
	Recording.add_command(data, simulation.tick_count, command)
	data["ticks"] = simulation.tick_count
	var check := DataCheck.new()
	var replayed := Recording.replay(JSON.parse_string(JSON.stringify(data)), check)

	assert_array(check.errors).is_empty()
	assert_str(StateHash.of(replayed)).is_equal(StateHash.of(simulation))


## The hero, a companion with water and two enemies side by side, and an offer after tick 1.
func _run(seed_value: int) -> Simulation:
	var simulation := Simulation.new(seed_value, Rect2(-10, -10, 20, 20))
	simulation.reactions = load(REACTIONS)
	simulation.power_ups.deck = (load(DECK) as PowerUpDeck).duplicate()
	simulation.power_ups.deck.offer_ticks = PackedInt32Array([1])
	var hero := _stats(1)
	hero.blow = _attack(12, ElementState.Element.WATER)
	hero.dash = (load("res://features/hero/hero.tres") as ActorStats).dash
	simulation.add_actor(hero, Vector2.ZERO)
	var companion := _stats(1)
	companion.attack.element = ElementState.Element.WATER
	simulation.add_actor(companion, Vector2(0, 0.5))
	simulation.add_actor(_stats(2), Vector2(1, 0))
	simulation.add_actor(_stats(2), Vector2(1.5, 0.5))
	return simulation


func _stats(side: int) -> ActorStats:
	var stats := ActorStats.new()
	stats.side = side
	stats.max_health = 100
	stats.speed = 4.0
	stats.attack = _attack(10, ElementState.Element.NONE)
	return stats


func _attack(damage: int, element: ElementState.Element) -> AttackStats:
	var attack := AttackStats.new()
	attack.damage = damage
	attack.reach = 2.0
	attack.element = element
	return attack


func _take(simulation: Simulation, title: String) -> void:
	var cards := simulation.power_ups.deck.cards
	for index in cards.size():
		if cards[index].title == title:
			simulation.power_ups.offered = [index + 1]
			PowerUpRules.choose(simulation, index + 1)
