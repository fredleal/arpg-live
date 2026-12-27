extends "res://tests/unit/resume_run_suite.gd"
## A `?seed=` link opened while a run is kept asks which one to play (`LinkQuestion`).

const LINK := "?seed=7"


func test_a_link_asks_while_a_run_is_kept() -> void:
	await _leave_a_run()

	var next := _open_link()

	assert_int(_menu(next).screen).is_equal(GameMenu.Screen.LINK)
	assert_str((_button(next, "Continue")).text).is_equal("CONTINUE_RUN")
	var warning: Label = _menu(next).find_child("Warning", true, false)
	assert_str(warning.text).is_equal("LINK_ENDS_RUN")
	assert_int(warning.get_index()).is_equal(_button(next, "PlayLink").get_index() - 1)
	await get_tree().process_frame


func test_leaving_the_question_open_keeps_the_run() -> void:
	await _leave_a_run()
	var before := FileAccess.get_file_as_string(_kept_path())

	var next := _open_link()
	_menu(next).back()
	_leave(next)

	assert_int(_menu(next).screen).is_equal(GameMenu.Screen.LINK)
	assert_str(FileAccess.get_file_as_string(_kept_path())).is_equal(before)
	await get_tree().process_frame


func test_the_kept_run_goes_on_from_a_link_and_is_not_offered_once_lost() -> void:
	var hash: String = await _leave_a_run()
	var next := _open_link()

	_button(next, "Continue").pressed.emit()

	assert_int(_menu(next).screen).is_equal(GameMenu.Screen.NONE)
	assert_str(StateHash.of(_world(next).simulation)).is_equal(hash)
	_lose(next)
	assert_bool(FileAccess.file_exists(_kept_path())).is_false()
	await get_tree().process_frame


func test_playing_the_seed_of_the_link_keeps_only_the_new_run() -> void:
	await _leave_a_run()
	var next := _open_link()

	_button(next, "PlayLink").pressed.emit()

	assert_int(_menu(next).screen).is_equal(GameMenu.Screen.NONE)
	assert_int(_world(next).simulation.seed_value).is_equal(7)
	assert_bool(FileAccess.file_exists(_kept_path())).is_false()
	_play(next, 30)
	_leave(next)
	assert_int(KeptRun.read(KeptStore.read(_kept_path())).seed_value).is_equal(7)
	await get_tree().process_frame


func test_a_run_from_a_link_that_was_lost_leaves_nothing_to_offer() -> void:
	await _leave_a_run()
	var next := _open_link()
	_button(next, "PlayLink").pressed.emit()
	_play(next, 30)

	_lose(next)
	await _close(next)

	assert_str(_button(_open(), "Continue").text).is_equal("CONTINUE")
	await get_tree().process_frame


func test_a_run_from_a_link_that_was_won_leaves_nothing_to_offer() -> void:
	await _leave_a_run()
	var next := _open_link()
	_button(next, "PlayLink").pressed.emit()
	next.start(7, DungeonDescent.FLOORS.count())
	_play(next, 30)

	_win(next)
	await _close(next)

	assert_str(_button(_open(), "Continue").text).is_equal("CONTINUE")
	await get_tree().process_frame


func test_without_a_kept_run_a_link_starts_at_once() -> void:
	var game := _open_link()

	assert_int(_menu(game).screen).is_equal(GameMenu.Screen.NONE)
	assert_int(_world(game).simulation.seed_value).is_equal(7)
	await get_tree().process_frame


# gdlint: disable=unused-argument
func test_keys_and_a_gamepad_answer_the_question(
	pad: bool, test_parameters := [[false], [true]]
) -> void:
	await _leave_a_run()
	var next := _open_link()
	await get_tree().process_frame

	for button: int in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A]:
		if pad:
			DeviceInput.pad(button as JoyButton, true)
			DeviceInput.pad(button as JoyButton, false)
		else:
			var key := KEY_DOWN if button == JOY_BUTTON_DPAD_DOWN else KEY_ENTER
			DeviceInput.key(key, true)
			DeviceInput.key(key, false)
		await get_tree().process_frame

	assert_int(_menu(next).screen).is_equal(GameMenu.Screen.NONE)
	assert_int(_world(next).simulation.seed_value).is_equal(7)


# gdlint: enable=unused-argument


## Plays a run and leaves it. Returns its state hash.
func _leave_a_run() -> String:
	var game := _open()
	_play(game, 30)
	_leave(game)
	var hash := StateHash.of(_world(game).simulation)
	await _close(game)
	return hash


func _open_link() -> Node:
	return _open(LINK)


func _lose(game: Node) -> void:
	_world(game).send(SimCommand.kill(1))
	_world(game).step()
