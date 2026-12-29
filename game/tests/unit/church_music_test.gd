extends GdUnitTestSuite
## The published game: the music of the church takes over from the town, and leaves room for a
## warning.

const GAME := "res://features/dungeon/dungeon_game.tscn"
const PATH := "user://church_music_test.save"

var _game: Node
var _menu: GameMenu
var _title: TitleMusic
var _music: ChurchMusic
var _fight: FightMusic


func before_test() -> void:
	DirAccess.remove_absolute(PATH)
	_game = auto_free(load(GAME).instantiate())
	_game.save_path = PATH
	add_child(_game)
	_menu = _game.get_node("Menu")
	_title = _game.get_node("TitleMusic")
	_music = _game.get_node("ChurchMusic")
	_fight = (_game.get_node("FightSounds") as FightSounds).music()
	_menu.play_chosen.emit()
	_show(GameMenu.Screen.NONE)
	_press()


func after_test() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(PATH)


func test_the_square_plays_no_church() -> void:
	_music.advance(1.0)

	assert_bool(_music.voice(ChurchScore.Part.FLOOR_1).playing).is_false()


func test_the_church_fades_in_in_place_of_the_generated_music() -> void:
	_enter()
	_music.advance(PlaceMusic.CHANGE_SECONDS)

	assert_bool(_music.voice(ChurchScore.Part.FLOOR_1).playing).is_true()
	assert_bool(_music.voice(ChurchScore.Part.DRUMS).playing).is_true()
	assert_float(_volume()).is_equal_approx(ChurchMusic.VOLUME, 0.01)
	assert_float(_music.voice(ChurchScore.Part.DRUMS).volume_linear).is_zero()
	assert_float(_fight.level(MusicMaker.Layer.CALM)).is_zero()
	assert_float(_fight.level(MusicMaker.Layer.FIGHT)).is_zero()


func test_a_warning_lowers_the_music_for_a_moment() -> void:
	_enter()
	_music.advance(PlaceMusic.CHANGE_SECONDS)

	_music.hear([SimEvent.new(SimEvent.Kind.PREPARE, 2, 1)] as Array[SimEvent])
	var lowered := _volume()
	_music.advance(ChurchMusic.DUCK_SECONDS + 0.1)

	assert_float(lowered).is_equal_approx(ChurchMusic.VOLUME * ChurchMusic.DUCKED, 0.01)
	assert_float(_volume()).is_equal_approx(ChurchMusic.VOLUME, 0.01)


func test_the_pause_menu_lowers_the_music() -> void:
	_enter()
	_music.advance(PlaceMusic.CHANGE_SECONDS)

	_show(GameMenu.Screen.PAUSE)
	_music.advance(0.1)

	assert_bool(get_tree().paused).is_true()
	assert_float(_volume()).is_equal_approx(ChurchMusic.VOLUME * FightMusic.LOWERED, 0.01)


func test_the_silence_at_the_boss_waits_in_the_pause_menu() -> void:
	_enter()
	_stand_with_the_boss()
	_music.advance(0.1)

	_show(GameMenu.Screen.PAUSE)
	_music.advance(ChurchScore.SILENCE_SECONDS * 2)

	assert_float(_music.score.volume(ChurchScore.Part.BOSS)).is_zero()


func test_under_a_warning_the_music_stays_quieter_than_the_warning() -> void:
	var notes: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://features/sound/town_theme.json")
	)
	var floors: float = notes.mixes.church_floor_3.peak
	var loudest: float = (floors + notes.mixes.church_drums.peak) * ChurchMusic.VOLUME

	assert_float(loudest * ChurchMusic.DUCKED).is_less(SoundMaker.PEAKS[SoundMaker.Kind.PREPARE])


func test_the_pieces_repeat_and_the_ends_are_short() -> void:
	var floor_1: AudioStreamOggVorbis = load("res://features/sound/church_theme.ogg")
	for part: String in ["church_floor_2", "church_floor_3", "church_drums"]:
		var piece: AudioStreamOggVorbis = load("res://features/sound/%s.ogg" % part)
		assert_float(piece.get_length()).is_equal_approx(floor_1.get_length(), 0.001)
		assert_bool(piece.loop).is_true()
	for end: String in ["church_win", "church_death"]:
		var piece: AudioStreamOggVorbis = load("res://features/sound/%s.ogg" % end)
		assert_float(piece.get_length()).is_less(12.0)
		assert_bool(piece.loop).is_false()


## On the last floor, in the room of the guard of the exit.
func _stand_with_the_boss() -> void:
	_game.start(1, 3)
	var simulation: Simulation = (_game.get_node("World") as World).simulation
	var guard := simulation.actor(simulation.exit_guard)
	var sounds: FightSounds = _game.get_node("FightSounds")
	simulation.actor(sounds.hero_id()).position = guard.position
	assert_object(BossRules.fighting_guard(simulation, sounds.hero_id())).is_not_null()


func _volume() -> float:
	return _music.voice(ChurchScore.Part.FLOOR_1).volume_linear


func _enter() -> void:
	(_game.get_node("Town") as Town).entered.emit()
	_show(GameMenu.Screen.NONE)


func _press() -> void:
	var press := InputEventKey.new()
	press.pressed = true
	_music._input(press)


func _show(screen: GameMenu.Screen) -> void:
	_menu.show_screen(screen)
	_title.follow()
