extends GdUnitTestSuite
## The published game: the guitar on the title and in the square, the music of the fight in a run.

const GAME := "res://features/dungeon/dungeon_game.tscn"
const PATH := "user://title_music_test.save"

var _game: Node
var _menu: GameMenu
var _title: TitleMusic
var _fight: FightMusic


func before_test() -> void:
	DirAccess.remove_absolute(PATH)
	_game = auto_free(load(GAME).instantiate())
	_game.save_path = PATH
	add_child(_game)
	_menu = _game.get_node("Menu")
	_title = _game.get_node("TitleMusic")
	_fight = (_game.get_node("FightSounds") as FightSounds).music()


func after_test() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(PATH)


func test_the_title_and_the_options_opened_there_play_the_guitar() -> void:
	_show(GameMenu.Screen.TITLE)
	assert_bool(_title.music.there).is_true()
	assert_float(_fight.level(MusicMaker.Layer.CALM)).is_zero()

	_menu.open_options()
	_title.follow()

	assert_bool(_title.music.there).is_true()


func test_a_run_and_its_pause_do_not() -> void:
	_show(GameMenu.Screen.NONE)
	assert_bool(_title.music.there).is_false()
	assert_float(_fight.level(MusicMaker.Layer.CALM)).is_equal(1.0)

	_show(GameMenu.Screen.PAUSE)
	_menu.open_options()
	_title.follow()

	assert_bool(_title.music.there).is_false()


func test_the_square_and_its_pause_play_the_guitar_until_the_hero_goes_in() -> void:
	_menu.play_chosen.emit()
	_show(GameMenu.Screen.NONE)
	assert_bool(_title.music.there).is_true()
	assert_float(_fight.level(MusicMaker.Layer.CALM)).is_zero()

	_show(GameMenu.Screen.PAUSE)
	assert_bool(_title.music.there).is_true()

	(_game.get_node("Town") as Town).entered.emit()
	_show(GameMenu.Screen.NONE)

	assert_bool(_title.music.there).is_false()
	assert_float(_fight.level(MusicMaker.Layer.CALM)).is_equal(1.0)


func _show(screen: GameMenu.Screen) -> void:
	_menu.show_screen(screen)
	_title.follow()
