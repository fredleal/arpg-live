extends GdUnitTestSuite
## What a hit on a group looks and sounds like: a shake, a freeze and a deeper sound.

const EFFECTS := "res://features/combat/combat_effects.tscn"
const SOUNDS := "res://features/sound/fight_sounds.tscn"

var _world: World
var _effects: CombatEffects
var _sounds: FightSounds
var _played: Array[SoundMaker.Kind] = []
var _hero: int
var _enemy: int


func before_test() -> void:
	_played = []
	_world = auto_free(World.new())
	_world.start(Rect2(-8, -8, 16, 16))
	_hero = _add_fighter(Vector2.ZERO, 5)
	_enemy = _add_fighter(Vector2(1, 0), 0)
	_world.simulation.actor(_hero).stats.attack.arc_degrees = 180
	var folder := create_temp_dir("group_hit_effects")
	_effects = auto_free(load(EFFECTS).instantiate())
	add_child(_effects)
	_effects.shake.choice_path = folder.path_join("none.json")
	_effects.follow(_world)
	_sounds = auto_free(load(SOUNDS).instantiate())
	var sounds := _sounds
	sounds.choice_path = folder.path_join("sound.cfg")
	sounds.started.connect(func(kind: SoundMaker.Kind) -> void: _played.append(kind))
	add_child(sounds)
	sounds.follow(_world, _hero)


func after_test() -> void:
	DirAccess.remove_absolute(_effects.shake.choice_path)
	RenderingServer.render_loop_enabled = true


func test_a_swing_that_reaches_three_shakes_freezes_and_sounds_deeper() -> void:
	_swing_at_group(2)

	assert_vector(_effects.shake.offset_now()).is_not_equal(Vector2.ZERO)
	assert_bool(_effects.freeze.waiting()).is_true()
	assert_array(_played).contains_exactly([SoundMaker.Kind.GROUP])


func test_one_that_reaches_six_sounds_deeper_still() -> void:
	_swing_at_group(5)

	assert_array(_played).contains_exactly([SoundMaker.Kind.CRUSH])


func test_a_swing_that_reaches_two_does_none_of_it() -> void:
	_swing_at_group(1)

	assert_vector(_effects.shake.offset_now()).is_equal(Vector2.ZERO)
	assert_bool(_effects.freeze.waiting()).is_false()
	assert_array(_played).contains_exactly([SoundMaker.Kind.HIT])


func test_without_motion_a_group_neither_shakes_nor_freezes() -> void:
	ShakeChoice.keep(false, _effects.shake.choice_path)

	_swing_at_group(2)

	assert_vector(_effects.shake.offset_now()).is_equal(Vector2.ZERO)
	assert_bool(_effects.freeze.waiting()).is_false()


func test_a_hit_on_a_group_does_not_cut_off_a_reaction_that_is_still_heard() -> void:
	_sounds.play(SoundMaker.Kind.EXPLODE)

	_swing_at_group(2)

	assert_array(_played).contains_exactly([SoundMaker.Kind.EXPLODE])


func test_many_equal_sounds_are_one_that_is_louder_up_to_full() -> void:
	var one := FightSounds.loudness(1)

	assert_float(one).is_less(0.0)
	assert_float(FightSounds.loudness(2)).is_greater(one)
	assert_float(FightSounds.loudness(50)).is_equal(0.0)


## The freeze, the shake and the sounds are only shown.
func test_it_changes_nothing_in_the_run() -> void:
	_swing_at_group(5)
	var watched := StateHash.of(_world.simulation)

	before_test()
	for connection in _world.ticked.get_connections():
		_world.ticked.disconnect(connection.callable)
	_swing_at_group(5)

	assert_str(StateHash.of(_world.simulation)).is_equal(watched)


## The hero swings at the enemy and at `more` others beside it.
func _swing_at_group(more: int) -> void:
	for index in more:
		_add_fighter(Vector2(1, 0.2 * (index + 1)), 0)
	_world.send(SimCommand.attack(_hero, _enemy))
	_world.step()


func _add_fighter(at: Vector2, damage: int) -> int:
	var stats := ActorStats.new()
	stats.max_health = 100
	stats.attack = AttackStats.new()
	stats.attack.damage = damage
	stats.attack.reach = 3.0
	stats.attack.cooldown_ticks = 2
	return _world.simulation.add_actor(stats, at)
