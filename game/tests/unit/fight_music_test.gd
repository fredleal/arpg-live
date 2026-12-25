extends GdUnitTestSuite
## When each layer of the music is heard.

const PATH := "user://fight_music_test.cfg"

var _world: World
var _sounds: FightSounds
var _music: FightMusic
var _hero: int
var _enemy: int


func before_test() -> void:
	DirAccess.remove_absolute(PATH)
	_world = auto_free(World.new())
	_world.start(Rect2(-8, -8, 16, 16))
	_hero = _add_fighter(Vector2.ZERO)
	_enemy = _add_fighter(Vector2(1, 0))
	_sounds = auto_free(load("res://features/sound/fight_sounds.tscn").instantiate())
	_sounds.choice_path = PATH
	add_child(_sounds)
	_sounds.follow(_world, _hero)
	_music = _sounds.get_node("Music")


func after() -> void:
	DirAccess.remove_absolute(PATH)


func test_nothing_plays_before_the_first_press() -> void:
	assert_bool(_is_playing(MusicMaker.Layer.CALM)).is_false()

	_press()

	for layer: MusicMaker.Layer in MusicMaker.Layer.values():
		assert_bool(_is_playing(layer)).is_true()
	_assert_levels(1.0, 0.0, 0.0)


func test_the_fight_layer_comes_with_a_hit_and_goes_after_a_quiet_while() -> void:
	_press()
	_hit_hero()

	_assert_levels(1.0, 1.0, 0.0)

	for tick in FightMusic.FIGHT_TICKS - 1:
		_world.step()
	_music.update()
	_assert_levels(1.0, 1.0, 0.0)

	_world.step()
	_music.update()

	_assert_levels(1.0, 0.0, 0.0)
	assert_bool(_world.simulation.actor(_hero).health.is_dead()).is_false()


func test_the_low_layer_comes_with_a_third_of_the_health() -> void:
	_press()
	_world.simulation.actor(_hero).health.apply_damage(7)
	_world.step()
	_music.update()

	_assert_levels(1.0, 0.0, 1.0)


func test_a_lost_run_is_calm_again() -> void:
	_press()
	_world.simulation.actor(_hero).health.apply_damage(9)
	_hit_hero()

	_assert_levels(1.0, 0.0, 0.0)


func test_a_paused_or_hidden_game_lowers_the_music() -> void:
	_press()
	_world.paused = true
	_music.update()
	_assert_levels(FightMusic.LOWERED, 0.0, 0.0)

	_world.paused = false
	_music.set_hidden(true)
	_assert_levels(FightMusic.LOWERED, 0.0, 0.0)
	var calm := _music.voice(MusicMaker.Layer.CALM)
	assert_float(calm.volume_linear).is_equal_approx(FightMusic.LOWERED, 0.001)

	_music.set_hidden(false)
	_assert_levels(1.0, 0.0, 0.0)


func test_the_sound_button_stops_the_music_and_starts_it_again() -> void:
	_press()
	var button: Button = _sounds.get_node("Buttons/Sound")

	button.pressed.emit()
	assert_bool(_is_playing(MusicMaker.Layer.CALM)).is_false()

	button.pressed.emit()
	assert_bool(_is_playing(MusicMaker.Layer.CALM)).is_true()


func _press() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	_music._input(event)


func _hit_hero() -> void:
	_world.send(SimCommand.attack(_enemy, _hero))
	_world.step()
	# One hit: an attack order would repeat until the hero dies.
	_world.simulation.actor(_enemy).order = SimActor.Order.NONE
	_music.update()


func _is_playing(layer: MusicMaker.Layer) -> bool:
	return _music.voice(layer).playing


func _assert_levels(calm: float, fight: float, low: float) -> void:
	assert_float(_music.level(MusicMaker.Layer.CALM)).is_equal_approx(calm, 0.001)
	assert_float(_music.level(MusicMaker.Layer.FIGHT)).is_equal_approx(fight, 0.001)
	assert_float(_music.level(MusicMaker.Layer.LOW)).is_equal_approx(low, 0.001)


func _add_fighter(at: Vector2) -> int:
	var stats := ActorStats.new()
	stats.max_health = 10
	stats.attack = AttackStats.new()
	stats.attack.damage = 1
	stats.attack.reach = 3.0
	return _world.simulation.add_actor(stats, at)
