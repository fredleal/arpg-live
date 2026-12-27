extends GdUnitTestSuite
## What a player hears of a fight: a sound per kind of event, one voice each, and a button to turn
## them off that is remembered.

const SCENE := "res://features/sound/fight_sounds.tscn"
const PATH := "user://fight_sounds_test.cfg"

var _world: World
var _sounds: FightSounds
var _played: Array[SoundMaker.Kind] = []
var _hero: int
var _enemy: int


func before_test() -> void:
	# The texts checked here are the English ones, also on a computer in another language.
	TranslationServer.set_locale("en")
	DirAccess.remove_absolute(PATH)
	_played = []
	_world = auto_free(World.new())
	_world.start(Rect2(-8, -8, 16, 16))
	_hero = _add_fighter(Vector2.ZERO, 5)
	_enemy = _add_fighter(Vector2(1, 0), 4)
	_sounds = _new_sounds()
	_sounds.follow(_world, _hero)


func after() -> void:
	DirAccess.remove_absolute(PATH)


func test_a_hit_is_heard() -> void:
	_world.send(SimCommand.attack(_hero, _enemy))

	_world.step()

	assert_array(_played).contains_exactly([SoundMaker.Kind.HIT])


func test_the_start_of_a_prepared_attack_is_heard() -> void:
	_world.simulation.actor(_enemy).stats.attack.prepare_ticks = 5
	_world.send(SimCommand.attack(_enemy, _hero))

	_world.step()

	assert_array(_played).contains_exactly([SoundMaker.Kind.PREPARE])


func test_the_death_of_the_last_enemy_is_heard_and_then_the_win_once() -> void:
	_world.send(SimCommand.attack(_hero, _enemy))

	for tick in 10:
		_world.step()

	var expected := [SoundMaker.Kind.HIT, SoundMaker.Kind.HIT]
	expected.append_array([SoundMaker.Kind.DEATH, SoundMaker.Kind.WIN])
	assert_array(_played).contains_exactly(expected)


func test_the_death_of_the_hero_is_heard_as_a_loss() -> void:
	_world.simulation.actor(_hero).health.apply_damage(9)
	_world.send(SimCommand.attack(_enemy, _hero))

	_world.step()

	assert_array(_played).contains(
		[SoundMaker.Kind.HIT, SoundMaker.Kind.DEATH, SoundMaker.Kind.LOSE]
	)
	assert_array(_played).not_contains([SoundMaker.Kind.WIN])


func test_many_hits_in_one_tick_are_one_sound() -> void:
	for side in [Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var other := _add_fighter(side, 1)
		_world.send(SimCommand.attack(other, _enemy))

	_world.step()

	assert_array(_played).contains_exactly([SoundMaker.Kind.HIT])


func test_every_kind_has_one_voice_and_all_together_stay_under_full_volume() -> void:
	var loudest := 0.0
	for kind: SoundMaker.Kind in SoundMaker.Kind.values():
		assert_int(_sounds.voice(kind).max_polyphony).is_equal(1)
		# A fight is won or lost, not both, and the exit opens instead of a death.
		# One reaction or group hit is heard instead of the hits, and is no louder than them.
		if kind in FightSounds.ON_THE_HIT_VOICE:
			assert_float(SoundMaker.PEAKS[kind]).is_less_equal(
				SoundMaker.PEAKS[SoundMaker.Kind.HIT]
			)
		elif kind in FightSounds.ON_THE_PREPARE_VOICE:
			assert_float(SoundMaker.PEAKS[kind]).is_less_equal(
				SoundMaker.PEAKS[SoundMaker.Kind.PREPARE]
			)
		elif kind != SoundMaker.Kind.LOSE and kind != SoundMaker.Kind.OPEN:
			loudest += SoundMaker.PEAKS[kind]

	assert_float(loudest).is_less_equal(1.0)
	assert_float(SoundMaker.PEAKS[SoundMaker.Kind.OPEN]).is_less_equal(
		SoundMaker.PEAKS[SoundMaker.Kind.DEATH]
	)
	assert_float(SoundMaker.PEAKS[SoundMaker.Kind.LOSE]).is_less_equal(
		SoundMaker.PEAKS[SoundMaker.Kind.WIN]
	)


func test_the_hit_and_the_reactions_share_one_voice_so_that_they_never_add_up() -> void:
	for kind in FightSounds.ON_THE_HIT_VOICE:
		assert_object(_sounds.voice(kind)).is_same(_sounds.voice(SoundMaker.Kind.HIT))


func test_a_hit_does_not_cut_off_a_reaction_that_is_still_heard() -> void:
	_sounds.play(SoundMaker.Kind.EXPLODE)
	_sounds.play(SoundMaker.Kind.HIT)
	_sounds.play(SoundMaker.Kind.FREEZE)

	assert_array(_played).contains_exactly([SoundMaker.Kind.EXPLODE, SoundMaker.Kind.FREEZE])


func test_listening_does_not_change_the_fight() -> void:
	_world.send(SimCommand.attack(_hero, _enemy))
	for tick in 10:
		_world.step()
	var heard := StateHash.of(_world.simulation)

	_world.start(Rect2(-8, -8, 16, 16))
	_hero = _add_fighter(Vector2.ZERO, 5)
	_enemy = _add_fighter(Vector2(1, 0), 4)
	_world.ticked.disconnect(_sounds._hear)
	_world.send(SimCommand.attack(_hero, _enemy))
	for tick in 10:
		_world.step()

	assert_str(StateHash.of(_world.simulation)).is_equal(heard)


func test_the_button_turns_the_sound_off_and_on() -> void:
	var button: Button = _sounds.get_node("Buttons/Sound")
	assert_str(button.text).is_equal("Sound on")

	button.pressed.emit()
	_world.send(SimCommand.attack(_hero, _enemy))
	_world.step()

	assert_str(button.text).is_equal("Sound off")
	assert_array(_played).is_empty()

	button.pressed.emit()
	_sounds.play(SoundMaker.Kind.HIT)

	assert_array(_played).contains_exactly([SoundMaker.Kind.HIT])


func test_the_choice_is_kept_for_the_next_visit() -> void:
	(_sounds.get_node("Buttons/Sound") as Button).pressed.emit()

	var next := _new_sounds()
	next.play(SoundMaker.Kind.HIT)

	assert_str((next.get_node("Buttons/Sound") as Button).text).is_equal("Sound off")
	assert_array(_played).is_empty()


func _new_sounds() -> FightSounds:
	var sounds: FightSounds = auto_free(load(SCENE).instantiate())
	sounds.choice_path = PATH
	sounds.started.connect(func(kind: SoundMaker.Kind) -> void: _played.append(kind))
	add_child(sounds)
	return sounds


func _add_fighter(at: Vector2, damage: int) -> int:
	var stats := ActorStats.new()
	stats.max_health = 10
	stats.attack = AttackStats.new()
	stats.attack.damage = damage
	stats.attack.reach = 3.0
	stats.attack.cooldown_ticks = 2
	return _world.simulation.add_actor(stats, at)
