extends GdUnitTestSuite
## The title, the choice of class, the pause and the options of the game, with the keyboard.

const GAME := "res://features/dungeon/dungeon_game.tscn"

var _path: String
var _scene: GdUnitSceneRunner
var _menu: GameMenu
var _world: World


func before_test() -> void:
	_path = create_temp_dir("game_menu").path_join("player.json")
	DirAccess.remove_absolute(_path)
	var game: Node = auto_free((load(GAME) as PackedScene).instantiate())
	game.save_path = _path
	_scene = scene_runner(game)
	_menu = game.get_node("Menu")
	_world = game.get_node("World")
	await _scene.simulate_frames(2)


func after_test() -> void:
	get_tree().paused = false
	TranslationServer.set_locale("en")
	AudioServer.set_bus_volume_db(0, 0.0)


func test_the_game_opens_on_the_title_and_two_presses_start_it() -> void:
	assert_int(_menu.screen).is_equal(GameMenu.Screen.TITLE)
	assert_str(_focused()).is_equal("Play")
	await _scene.simulate_frames(5)
	assert_int(_world.simulation.tick_count).is_equal(0)

	await _press([KEY_ENTER])
	assert_str(_focused()).is_equal("warrior")
	await _press([KEY_ENTER])
	await _scene.simulate_frames(5)

	assert_int(_menu.screen).is_equal(GameMenu.Screen.NONE)
	assert_int(_world.simulation.tick_count).is_greater(0)


func test_esc_and_a_hidden_tab_pause_the_run_and_esc_goes_on() -> void:
	await _press([KEY_ENTER, KEY_ENTER, KEY_ESCAPE])
	assert_int(_menu.screen).is_equal(GameMenu.Screen.PAUSE)
	var tick := _world.simulation.tick_count
	await _scene.simulate_frames(5)
	assert_int(_world.simulation.tick_count).is_equal(tick)

	await _press([KEY_ESCAPE])
	assert_int(_menu.screen).is_equal(GameMenu.Screen.NONE)

	_menu.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_int(_menu.screen).is_equal(GameMenu.Screen.PAUSE)


func test_the_start_button_of_a_gamepad_pauses() -> void:
	await _press([KEY_ENTER, KEY_ENTER])

	DeviceInput.pad(JOY_BUTTON_START, true)
	DeviceInput.pad(JOY_BUTTON_START, false)

	assert_int(_menu.screen).is_equal(GameMenu.Screen.PAUSE)


func test_new_dungeon_keeps_the_next_seed() -> void:
	var first := _world.simulation.seed_value

	await _press([KEY_ENTER])
	_button("NewDungeon").grab_focus()
	await _press([KEY_ENTER, KEY_ENTER])
	(_menu.get_parent().get_node("Town") as Town).entered.emit()

	assert_int(_world.simulation.seed_value).is_equal(first + 1)
	assert_int(PlayerSave.load_file(_path).last_seed).is_equal(first + 1)


func test_a_typed_seed_starts_that_dungeon_and_is_not_kept() -> void:
	await _open_seed_pad()
	assert_int(_menu.screen).is_equal(GameMenu.Screen.SEED)

	await _press([KEY_4, KEY_2])
	_button("Start").grab_focus()
	await _press([KEY_ENTER])
	assert_int(_menu.screen).is_equal(GameMenu.Screen.CHOICE)
	await _press([KEY_ENTER])
	(_menu.get_parent().get_node("Town") as Town).entered.emit()

	assert_int(_world.simulation.seed_value).is_equal(42)
	assert_int(_menu.screen).is_equal(GameMenu.Screen.NONE)
	assert_int(PlayerSave.load_file(_path).last_seed).is_equal(0)


func test_options_change_and_are_kept() -> void:
	await _press([KEY_DOWN, KEY_ENTER])
	assert_int(_menu.screen).is_equal(GameMenu.Screen.OPTIONS)

	for name: String in ["Quieter", "Language", "FullScreen"]:
		_button(name).grab_focus()
		await _press([KEY_ENTER])
		assert_str(_focused()).is_equal(name)
	var kept := GameOptions.load_from(_path)

	assert_int(kept.volume).is_equal(90)
	assert_str(kept.language).is_equal("pt")
	assert_bool(kept.full_screen).is_true()
	assert_float(db_to_linear(AudioServer.get_bus_volume_db(0))).is_equal_approx(0.9, 0.001)
	await _press([KEY_ESCAPE])
	assert_int(_menu.screen).is_equal(GameMenu.Screen.TITLE)


func _open_seed_pad() -> void:
	await _press([KEY_ENTER])
	_button("ChooseSeed").grab_focus()
	await _press([KEY_ENTER])


func _press(keys: Array) -> void:
	for keycode: Key in keys:
		DeviceInput.key(keycode, true)
		DeviceInput.key(keycode, false)
		await get_tree().process_frame


func _button(button_name: String) -> Button:
	return _menu.find_child(button_name, true, false)


func _focused() -> String:
	var owner := _menu.get_viewport().gui_get_focus_owner()
	return owner.name if owner else ""


func test_a_seed_or_a_scene_in_the_address_skips_the_title() -> void:
	assert_bool(LinkQuestion.skips_title("?seed=3")).is_true()
	assert_bool(LinkQuestion.skips_title("?lang=pt&scene=dungeon_game")).is_true()
	assert_bool(LinkQuestion.skips_title("?lang=pt")).is_false()
	assert_bool(LinkQuestion.skips_title("")).is_false()


func test_enter_after_a_typed_seed_starts_that_dungeon() -> void:
	await _open_seed_pad()

	await _press([KEY_4, KEY_KP_2, KEY_ENTER, KEY_ENTER])

	assert_int(_menu.screen).is_equal(GameMenu.Screen.NONE)
	(_menu.get_parent().get_node("Town") as Town).entered.emit()

	assert_int(_world.simulation.seed_value).is_equal(42)


func test_the_volume_leaves_the_language_of_the_address() -> void:
	var save := PlayerSave.new()
	save.options = {"language": "pt"}
	save.save_file(_path)
	_menu.apply_options("?lang=en")
	await _press([KEY_DOWN, KEY_ENTER])

	_button("Quieter").grab_focus()
	await _press([KEY_ENTER])

	assert_str(TranslationServer.get_locale()).is_equal("en")


func test_a_third_language_changes_at_the_first_press() -> void:
	TranslationServer.set_locale("de")
	await _press([KEY_DOWN, KEY_ENTER])

	_button("Language").grab_focus()
	await _press([KEY_ENTER])

	assert_str(TranslationServer.get_locale()).is_equal("pt")
