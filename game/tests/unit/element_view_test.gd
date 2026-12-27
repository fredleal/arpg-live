extends GdUnitTestSuite
## What a player sees and hears of marks and reactions, drawn from the state and the events only.

const TABLE := preload("res://features/elements/reactions.tres")
const EFFECTS := "res://features/combat/combat_effects.tscn"

var _world: World
var _effects: CombatEffects
var _hero: int
var _enemy: int


func before_test() -> void:
	_world = auto_free(World.new())
	_start_run()
	_effects = auto_free(load(EFFECTS).instantiate())
	add_child(_effects)
	_effects.follow(_world)


func test_a_mark_shows_its_element_and_that_it_is_about_to_end() -> void:
	var target := _world.simulation.actor(_enemy)
	ElementRules.mark(_world.simulation, target, ElementState.Element.WATER)

	assert_array(_signs(target)).contains_exactly([ElementIcons.Icon.DROP])
	assert_bool(ElementSigns.is_ending(_world.simulation, target)).is_false()
	_world.simulation.tick_count = TABLE.mark_ticks - 1
	assert_bool(ElementSigns.is_ending(_world.simulation, target)).is_true()
	_world.simulation.tick_count = TABLE.mark_ticks
	assert_array(_signs(target)).is_empty()


func test_each_element_has_its_own_shape() -> void:
	var seen: Array = []
	for element: ElementState.Element in [1, 2, 3]:
		var target := _world.simulation.actor(_enemy)
		ElementRules.mark(_world.simulation, target, element)
		assert_bool(_signs(target)[0] in seen).is_false()
		seen.append(_signs(target)[0])


func test_what_lasts_shows_as_long_as_it_lasts() -> void:
	var target := _world.simulation.actor(_enemy)
	var state := target.elements
	state.frozen_until = 10
	state.shocked_until = 20
	state.blind_until = 30
	state.burn_until = 40

	var all := [ElementIcons.Icon.SNOWFLAKE, ElementIcons.Icon.STAR]
	all.append_array([ElementIcons.Icon.BLIND, ElementIcons.Icon.EMBERS])
	assert_array(_signs(target)).contains_exactly(all)
	_world.simulation.tick_count = 25
	assert_array(_signs(target)).contains_exactly(all.slice(2))
	_world.simulation.tick_count = 40
	assert_array(_signs(target)).is_empty()


func test_each_reaction_is_named_where_it_happens_and_looks_different() -> void:
	var looks: Array = []
	for reaction: Reaction in TABLE.reactions:
		_effects.bursts.clear()
		_set_off(reaction)

		var burst := _effects.bursts.shown()[0]
		assert_vector(burst.at).is_equal(Vector2(1, 0))
		assert_str(burst.key).is_equal("REACTION_" + reaction.effect_name().to_upper())
		assert_bool(ReactionBursts.look(reaction.effect) in looks).is_false()
		looks.append(ReactionBursts.look(reaction.effect))


func test_the_names_are_in_both_languages() -> void:
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for reaction: Reaction in TABLE.reactions:
			var key := "REACTION_" + reaction.effect_name().to_upper()
			assert_str(tr(key)).is_not_equal(key)
	TranslationServer.set_locale("en")


func test_a_jump_shows_whom_it_reached_and_an_explosion_how_far() -> void:
	var other := _add(Vector2(2, 0))
	_add(Vector2(-7, 0))

	_set_off(_of(Reaction.Effect.JUMP))
	_set_off(_of(Reaction.Effect.EXPLODE))

	var jump := _effects.bursts.shown()[0]
	assert_array(jump.reached).contains_exactly([_world.simulation.actor(other).position])
	assert_float(_effects.bursts.shown()[1].reach).is_equal(_of(Reaction.Effect.EXPLODE).reach)


func test_the_shown_reactions_are_reused_and_forgotten_with_their_run() -> void:
	for index in ReactionBursts.MOST * 2:
		_set_off(TABLE.reactions[0])
	assert_int(_effects.bursts.shown().size()).is_equal(ReactionBursts.MOST)
	assert_int(_effects.bursts.get_child_count()).is_equal(0)

	_start_run()
	await get_tree().process_frame

	assert_array(_effects.bursts.shown()).is_empty()


func test_each_reaction_is_heard_instead_of_the_hit_that_set_it_off() -> void:
	var heard: Array = []
	for reaction: Reaction in TABLE.reactions:
		var event := SimEvent.new(SimEvent.Kind.REACTION, _hero, _enemy)
		event.reaction = reaction
		var kinds := FightSounds.kinds_of([SimEvent.new(SimEvent.Kind.HIT, _hero, _enemy), event])
		assert_int(kinds.size()).is_equal(1)
		assert_bool(kinds.keys()[0] in heard).is_false()
		heard.append_array(kinds.keys())
		assert_float(SoundMaker.PEAKS[heard[-1]]).is_less_equal(
			SoundMaker.PEAKS[SoundMaker.Kind.HIT]
		)


func _signs(actor: SimActor) -> Array:
	return ElementSigns.icons_of(_world.simulation, actor)


func _set_off(reaction: Reaction) -> void:
	var simulation := _world.simulation
	simulation.events.clear()
	ElementRules.set_off(simulation, simulation.actor(_hero), simulation.actor(_enemy), reaction)
	_world.ticked.emit(simulation.events)


func _of(effect: Reaction.Effect) -> Reaction:
	for each: Reaction in TABLE.reactions:
		if each.effect == effect:
			return each
	return null


func _start_run() -> void:
	_world.start(Rect2(-8, -8, 16, 16))
	_world.simulation.reactions = TABLE
	_hero = _add(Vector2.ZERO)
	_enemy = _add(Vector2(1, 0))
	_world.simulation.hunt(_enemy, _hero)


func _add(at: Vector2) -> int:
	var stats := ActorStats.new()
	stats.max_health = 500
	var id := _world.simulation.add_actor(stats, at)
	if id > 2:
		_world.simulation.hunt(id, _hero)
	return id
