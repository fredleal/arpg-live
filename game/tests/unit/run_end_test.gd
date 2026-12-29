extends GdUnitTestSuite
## The end of a run in the published game: what defeated the hero, what stays and the way back to
## the town. Leaving a run from the pause asks first.

const GAME := "res://features/dungeon/dungeon_game.tscn"
const COAT: Item = preload("res://features/loot/padded_coat.tres")

var _path: String
var _runner: GdUnitSceneRunner
var _game: Node
var _world: World
var _town: Town


func before_test() -> void:
	_path = create_temp_dir("run_end").path_join("player.json")
	DirAccess.remove_absolute(_path)
	DirAccess.remove_absolute(_path.get_base_dir().path_join("kept_run.json"))
	_game = auto_free((load(GAME) as PackedScene).instantiate())
	_game.save_path = _path
	_runner = scene_runner(_game)
	_world = _game.get_node("World")
	_town = _game.get_node("Town")
	_world.allows_developer = true
	await _runner.simulate_frames(2)
	var menu: GameMenu = _game.get_node("Menu")
	menu.show_screen(GameMenu.Screen.CHOICE)
	(menu.find_child("warrior", true, false) as Button).pressed.emit()
	await _runner.simulate_frames(2)
	_town.entered.emit()
	await _runner.simulate_frames(2)


func after_test() -> void:
	get_tree().paused = false
	TranslationServer.set_locale("en")


func test_the_first_lost_run_says_what_stays_and_what_opened() -> void:
	_world.simulation.actor(Outcome.HERO).wear(COAT)
	await _die()

	var words := _text("Kept")
	assert_str(words).contains(ItemText.new().title(COAT))
	assert_str(words).contains(tr("SKILLS_OPENED"))
	assert_str(_text("Title")).is_equal(tr("YOU_LOST"))


func test_a_later_run_with_nothing_found_says_nothing_stays() -> void:
	PlayerSave.keep_option(SkillLocks.OPTION, true, _path)
	await _die()

	assert_bool((_node("Kept") as Label).visible).is_false()


func test_a_loss_names_what_defeated_the_hero() -> void:
	var tally := RunTally.new(Outcome.HERO)
	tally.killer = "brute"

	(_node("Summary") as RunSummary).present(tally, false, 1, 0, false)

	assert_str(_text("Title")).is_equal(tr("DEFEATED_BY") % RunText.kind("brute"))


func test_a_win_says_that_the_boss_fell() -> void:
	(_node("Summary") as RunSummary).present(RunTally.new(Outcome.HERO), true, 1, 0, false)

	assert_str(_text("Title")).is_equal(tr("BOSS_FELL"))


func test_one_large_button_goes_back_to_the_town() -> void:
	await _die()
	var end: Button = _game.get_node("Hud/End")

	assert_str(tr(end.text)).is_equal(tr("BACK_TO_TOWN"))
	assert_bool(end.has_focus()).is_true()
	assert_float(end.size.x).is_between(300.0, 600.0)
	assert_float(end.size.y).is_between(80.0, 120.0)
	(_game.get_node("Hud") as FightHud).advance(DeafTime.SECONDS)
	_runner.simulate_key_pressed(KEY_ENTER)
	await _runner.simulate_frames(4)

	assert_bool(_town.is_open()).is_true()


func test_nothing_of_the_fight_shows_behind_the_end() -> void:
	await _die()

	var backdrop: ColorRect = _node("Backdrop")
	assert_float(backdrop.color.a).is_equal(1.0)
	assert_vector(backdrop.get_global_rect().size).is_equal(backdrop.get_viewport_rect().size)
	var layer := (_game.get_node("Hud") as CanvasLayer).layer
	for name: String in ["Attack", "Skills", "PotionButton", "Minimap", "ScreenLayout"]:
		var other := _game.get_node(name)
		var layers := other.find_children("*", "CanvasLayer", true, false) + [other]
		for each: Node in layers:
			if each is CanvasLayer:
				assert_int((each as CanvasLayer).layer).is_less(layer)


func test_leaving_from_the_pause_asks_once() -> void:
	var menu: GameMenu = _game.get_node("Menu")
	menu.open_pause()
	(menu.find_child("Town", true, false) as Button).pressed.emit()
	await _runner.simulate_frames(2)

	assert_bool(_town.is_open()).is_false()
	assert_object(menu.find_child("Stay", true, false)).is_not_null()
	(menu.find_child("Leave", true, false) as Button).pressed.emit()
	await _runner.simulate_frames(2)

	assert_bool(_town.is_open()).is_true()


func test_staying_keeps_the_run() -> void:
	var menu: GameMenu = _game.get_node("Menu")
	menu.open_pause()
	(menu.find_child("Town", true, false) as Button).pressed.emit()
	(menu.find_child("Stay", true, false) as Button).pressed.emit()
	await _runner.simulate_frames(2)

	assert_int(menu.screen).is_equal(GameMenu.Screen.PAUSE)
	assert_bool(_town.is_open()).is_false()


func _die() -> void:
	_world.send(SimCommand.kill(Outcome.HERO))
	_world.step()
	await _runner.simulate_frames(3)


func _node(named: String) -> Node:
	return _game.find_child(named, true, false)


func _text(named: String) -> String:
	return (_node(named) as Label).text


func test_a_small_button_under_it_plays_the_lost_church_again() -> void:
	var lost := _world.simulation.seed_value
	await _die()
	var end: Button = _game.get_node("Hud/End")
	var same: Button = _node("Same")
	assert_object(end.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(same)
	assert_float(same.size.y).is_less(end.size.y)
	assert_float(same.global_position.y).is_greater_equal(end.get_global_rect().end.y)
	(_node("Summary") as RunSummary).same_asked.emit()
	await _runner.simulate_frames(2)
	_town.entered.emit()
	await _runner.simulate_frames(2)

	assert_int(_world.simulation.seed_value).is_equal(lost)
