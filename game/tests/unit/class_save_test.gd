extends "res://tests/unit/resume_run_suite.gd"
## Each class keeps its own progress and its own kept run (`ClassSave`).

const CLASSES := "res://features/classes/"
const ROGUES := "res://tests/classes/"
const OLD := '{"version": 5, "options": {"volume": 40, "played_a_run": true}, "dungeons_won": 2,'
const OLD_REST := ' "last_seed": 7, "run_times": {"6": 2700}}'


func before_test() -> void:
	super()
	HeroClasses.folder = ROGUES
	for path: String in [_rogue_path(), ClassSave.path(_kept_path(), "rogue")]:
		DirAccess.remove_absolute(path)


func after_test() -> void:
	super()
	HeroClasses.folder = CLASSES


func test_the_warrior_keeps_the_files_from_before_the_classes() -> void:
	assert_str(ClassSave.path("user://player.json", "warrior")).is_equal("user://player.json")
	assert_str(ClassSave.path("user://player.json", "")).is_equal("user://player.json")
	assert_str(ClassSave.path("user://player.json", "mage")).is_equal("user://player_mage.json")
	assert_str(ClassSave.path("", "mage")).is_equal("")


func test_an_old_save_is_the_warriors_and_a_new_class_starts_empty() -> void:
	_write(_path, OLD + OLD_REST)

	var warrior := PlayerSave.load_file(ClassSave.path(_path, "warrior"))
	var rogue := PlayerSave.load_file(_rogue_path())

	assert_int(warrior.dungeons_won).is_equal(2)
	assert_int(warrior.last_seed).is_equal(7)
	assert_dict(warrior.run_times).is_equal({6: 2700})
	assert_int(rogue.dungeons_won).is_equal(0)
	assert_dict(rogue.run_times).is_empty()


# gdlint: disable=unused-argument
func test_a_damaged_or_newer_save_of_one_class_leaves_the_others(
	text: String, test_parameters := [["{broken"], ['{"version": 99}']]
) -> void:
	_write(_path, OLD + OLD_REST)
	_write(_rogue_path(), text)

	var rogue := PlayerSave.load_file(_rogue_path())

	assert_str(rogue.set_aside).is_not_empty()
	assert_int(rogue.dungeons_won).is_equal(0)
	assert_int(PlayerSave.load_file(_path).dungeons_won).is_equal(2)
	SaveNews.forget()


# gdlint: enable=unused-argument


func test_times_and_opened_skills_are_of_the_class_that_plays() -> void:
	_write(_path, OLD + OLD_REST)
	var game := _open()
	_pick(game, "rogue")

	var locked := _world(game).simulation.actor(1).stats.skills.size()
	_play(game, 30)
	_world(game).send(SimCommand.kill(1))
	_world(game).step()

	assert_int(locked).is_greater(0)
	assert_bool(PlayerSave.load_file(_rogue_path()).options.has(SkillLocks.OPTION)).is_true()
	assert_int(PlayerSave.load_file(_path).dungeons_won).is_equal(2)
	await get_tree().process_frame


func test_another_class_does_not_erase_a_kept_run() -> void:
	var game := _open()
	_play(game, 30)
	var hash := StateHash.of(_world(game).simulation)

	_menu(game).show_screen(GameMenu.Screen.TITLE)
	_pick(game, "rogue")
	_play(game, 30)
	_leave(game)
	await _close(game)

	var next := _open()
	assert_str(_button(next, "Continue").text).is_equal("Continue the run: Rogue")
	_button(next, "Continue_warrior").pressed.emit()

	assert_str(StateHash.of(_world(next).simulation)).is_equal(hash)
	assert_bool(FileAccess.file_exists(ClassSave.path(_kept_path(), "rogue"))).is_true()
	await get_tree().process_frame


func test_a_win_is_kept_for_the_class_that_played() -> void:
	_write(_path, OLD + OLD_REST)
	var game := _open()
	_pick(game, "rogue")
	game.start(1, DungeonDescent.FLOORS.count())
	_play(game, 30)

	_win(game)

	var rogue := PlayerSave.load_file(_rogue_path())
	assert_int(rogue.dungeons_won).is_equal(1)
	assert_array(rogue.run_times.keys()).is_equal([1])
	assert_int(PlayerSave.load_file(_path).dungeons_won).is_equal(2)
	assert_dict(PlayerSave.load_file(_path).run_times).is_equal({6: 2700})
	await get_tree().process_frame


func test_the_run_that_was_continued_is_listed_first() -> void:
	var game := _open()
	_play(game, 30)
	_menu(game).show_screen(GameMenu.Screen.TITLE)
	_pick(game, "rogue")
	_play(game, 30)
	_leave(game)
	await _close(game)

	var next := _open()
	_button(next, "Continue_warrior").pressed.emit()
	_play(next, 30)
	_menu(next).show_screen(GameMenu.Screen.TITLE)

	assert_str(_button(next, "Continue").text).is_equal("Continue: Warrior")
	assert_str(str(PlayerSave.load_file(_path).options.get("class"))).is_equal("warrior")
	await get_tree().process_frame


func test_erasing_asks_which_class_and_asks_again() -> void:
	_write(_path, OLD + OLD_REST)
	var game := _open()
	_play(game, 30)
	_leave(game)
	await _close(game)
	var next := _open()
	_menu(next).open_options()

	_button(next, "EraseProgress").pressed.emit()
	_button(next, "warrior").pressed.emit()
	_button(next, "Keep").pressed.emit()
	assert_int(PlayerSave.load_file(_path).dungeons_won).is_equal(2)

	_button(next, "EraseProgress").pressed.emit()
	_button(next, "warrior").pressed.emit()
	_button(next, "Erase").pressed.emit()

	var save := PlayerSave.load_file(_path)
	assert_int(save.dungeons_won).is_equal(0)
	assert_dict(save.run_times).is_empty()
	assert_bool(save.options.has(SkillLocks.OPTION)).is_false()
	assert_float(save.options["volume"]).is_equal(40.0)
	assert_bool(FileAccess.file_exists(_kept_path())).is_false()
	_menu(next).show_screen(GameMenu.Screen.TITLE)
	assert_object(_button(next, "Continue")).is_null()
	await get_tree().process_frame


func test_a_paused_run_offers_no_erasing() -> void:
	var game := _open()
	_menu(game).show_screen(GameMenu.Screen.PAUSE)

	_menu(game).open_options()

	assert_object(_button(game, "EraseProgress")).is_null()
	await get_tree().process_frame


func _pick(game: Node, id: String) -> void:
	_menu(game).show_screen(GameMenu.Screen.CHOICE)
	_button(game, id).pressed.emit()
	# Through the square and the door of the church into the run.
	(game.get_node("Town") as Town).entered.emit()


func _rogue_path() -> String:
	return ClassSave.path(_path, "rogue")


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
