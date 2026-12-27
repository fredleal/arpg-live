extends "res://tests/unit/resume_run_suite.gd"
## Leaving the published game keeps the run, and the title goes on with it (`RunKeeper`).


func test_a_run_that_was_left_goes_on_with_the_same_state() -> void:
	var game := _open()
	_play(game, 240)
	var left := _world(game).simulation
	var hash := StateHash.of(left)
	var dealt: int = game._tally.dealt
	_leave(game)
	for tick in 300:
		_world(game).step()
	var later := StateHash.of(left)
	await _close(game)

	var next := _open()
	assert_str(_button(next, "Continue").text).is_equal("Continue the run: Warrior")
	_button(next, "Continue").pressed.emit()

	assert_int(_menu(next).screen).is_equal(GameMenu.Screen.NONE)
	assert_str(StateHash.of(_world(next).simulation)).is_equal(hash)
	assert_int(next._tally.ticks).is_equal(240)
	assert_int(next._tally.dealt).is_equal(dealt)
	for tick in 300:
		_world(next).step()
	assert_str(StateHash.of(_world(next).simulation)).is_equal(later)
	await get_tree().process_frame


func test_a_run_that_goes_on_can_be_left_again() -> void:
	var game := _open()
	_play(game, 60)
	_leave(game)
	await _close(game)
	var next := _open()
	_button(next, "Continue").pressed.emit()
	_play(next, 60)
	var hash := StateHash.of(_world(next).simulation)
	_leave(next)
	await _close(next)

	var last := _open()
	_button(last, "Continue").pressed.emit()

	assert_str(StateHash.of(_world(last).simulation)).is_equal(hash)
	await get_tree().process_frame


func test_a_run_on_a_lower_floor_goes_on_there() -> void:
	var game := _open()
	game.start(1, 2)
	_play(game, 120)
	var hash := StateHash.of(_world(game).simulation)
	_leave(game)
	await _close(game)

	var next := _open()
	_button(next, "Continue").pressed.emit()

	assert_str(StateHash.of(_world(next).simulation)).is_equal(hash)
	assert_str((next.get_node("Hud/Floor") as Label).text).contains("2")
	await get_tree().process_frame


func test_winning_a_floor_that_leads_down_keeps_the_run() -> void:
	var game := _open()
	_play(game, 30)
	_leave(game)

	_win(game)

	assert_bool(FileAccess.file_exists(_kept_path())).is_true()
	await get_tree().process_frame


# gdlint: disable=unused-argument
func test_a_bad_kept_run_is_refused_and_the_game_starts_normally(
	key: String,
	value: Variant,
	message: String,
	test_parameters := [
		["state", "bm90IGEgc3RhdGU=", "KEPT_BROKEN"],
		["hash", "0000", "KEPT_BROKEN"],
		["tally", {"ticks": 216001}, "KEPT_TOO_LONG"],
		["floor", 9, "KEPT_BROKEN"],
		["version", "another", "KEPT_OTHER_VERSION"],
	]
) -> void:
	var game := _open()
	_play(game, 30)
	_leave(game)
	await _close(game)
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_kept_path()))
	kept[key] = value
	KeptStore.write(_kept_path(), JSON.stringify(kept))

	var next := _open()
	_button(next, "Continue").pressed.emit()

	assert_int(_menu(next).screen).is_equal(GameMenu.Screen.TITLE)
	assert_object(_menu(next).find_child("Notice", true, false)).is_not_null()
	assert_str((_menu(next).find_child("Notice", true, false) as Label).text).is_equal(message)
	assert_object(_button(next, "Continue")).is_null()
	assert_int(_world(next).simulation.tick_count).is_equal(0)
	assert_bool(FileAccess.file_exists(_kept_path())).is_false()
	await get_tree().process_frame


# gdlint: enable=unused-argument


func test_dying_deletes_the_kept_run() -> void:
	var game := _open()
	_play(game, 30)
	_leave(game)
	assert_bool(FileAccess.file_exists(_kept_path())).is_true()

	_world(game).send(SimCommand.kill(1))
	_world(game).step()

	assert_bool(FileAccess.file_exists(_kept_path())).is_false()
	_leave(game)
	assert_bool(FileAccess.file_exists(_kept_path())).is_false()
	await get_tree().process_frame


func test_winning_deletes_the_kept_run() -> void:
	var game := _open()
	game.start(1, DungeonDescent.FLOORS.count())
	_play(game, 30)
	_leave(game)

	_win(game)

	assert_bool(FileAccess.file_exists(_kept_path())).is_false()
	await get_tree().process_frame


func test_a_new_dungeon_drops_the_kept_run() -> void:
	var game := _open()
	_play(game, 30)
	_leave(game)
	await _close(game)

	var next := _open()
	_button(next, "Play").pressed.emit()
	_button(next, "NewDungeon").pressed.emit()
	_button(next, "warrior").pressed.emit()

	assert_bool(FileAccess.file_exists(_kept_path())).is_false()
	await get_tree().process_frame


func test_the_title_of_a_run_in_play_does_not_offer_an_older_kept_one() -> void:
	var game := _open()
	_play(game, 30)
	_leave(game)
	await _close(game)

	var next := _open()
	# The new run is played without the title, with the kept one still there.
	_play(next, 30)
	_menu(next).show_screen(GameMenu.Screen.TITLE)

	assert_str(_button(next, "Continue").text).is_equal("Continue: Warrior")
	await get_tree().process_frame


func test_a_run_that_has_not_begun_does_not_replace_the_kept_one() -> void:
	var game := _open()
	_play(game, 30)
	_leave(game)
	await _close(game)
	var before := FileAccess.get_file_as_string(_kept_path())

	var next := _open()
	_leave(next)

	assert_str(FileAccess.get_file_as_string(_kept_path())).is_equal(before)
	await get_tree().process_frame


## The title pauses the game before the node of the charged attack has had a frame.
func test_a_run_left_while_charging_does_not_go_on_charging() -> void:
	var game := _open()
	_play(game, 30)
	_world(game).send(SimCommand.heavy(1))
	_world(game).step()
	_leave(game)
	await _close(game)

	var next := _open()
	_button(next, "Continue").pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_world(next).step()

	assert_int(_world(next).simulation.actor(1).held_since).is_equal(0)
