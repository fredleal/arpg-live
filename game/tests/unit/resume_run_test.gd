extends GdUnitTestSuite
## Leaving the published game keeps the run, and the title goes on with it (`RunKeeper`).

const GAME := "res://features/dungeon/dungeon_game.tscn"

var _path: String


func before_test() -> void:
	var folder := create_temp_dir("resume_run")
	_path = folder.path_join("player.json")
	DirAccess.remove_absolute(_path)
	DirAccess.remove_absolute(_kept_path())


func after_test() -> void:
	get_tree().paused = false


func test_a_run_that_was_left_goes_on_with_the_same_state() -> void:
	var game := _open()
	_play(game, 240)
	var hash := StateHash.of(_world(game).simulation)
	var dealt: int = game._tally.dealt
	_leave(game)
	await _close(game)

	var next := _open()
	assert_str(_button(next, "Continue").text).is_equal("CONTINUE_RUN")
	_button(next, "Continue").pressed.emit()

	assert_int(_menu(next).screen).is_equal(GameMenu.Screen.NONE)
	assert_str(StateHash.of(_world(next).simulation)).is_equal(hash)
	assert_int(next._tally.ticks).is_equal(240)
	assert_int(next._tally.dealt).is_equal(dealt)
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


# gdlint: disable=unused-argument
func test_a_bad_kept_run_is_refused_and_the_game_starts_normally(
	key: String,
	value: Variant,
	message: String,
	test_parameters := [
		["commands", "H4sIbroken", "KEPT_BROKEN"],
		["hash", "0000", "KEPT_BROKEN"],
		["ticks", 216001, "KEPT_TOO_LONG"],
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
	assert_str(_button(next, "Continue").text).is_equal("CONTINUE")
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
	_play(game, 30)
	_leave(game)
	var simulation := _world(game).simulation
	for each: SimActor in simulation.actors():
		if each.id != 1:
			_world(game).send(SimCommand.kill(each.id))
	_world(game).send(SimCommand.teleport(1, simulation.exit_point))
	_world(game).step()

	assert_int(Outcome.of(simulation, 1)).is_equal(Outcome.Result.WON)
	assert_bool(FileAccess.file_exists(_kept_path())).is_false()
	await get_tree().process_frame


func test_a_new_dungeon_drops_the_kept_run() -> void:
	var game := _open()
	_play(game, 30)
	_leave(game)
	await _close(game)

	var next := _open()
	_button(next, "NewDungeon").pressed.emit()

	assert_bool(FileAccess.file_exists(_kept_path())).is_false()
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


## What a scene removed is freed with the next frame, so that goes by first.
func _close(game: Node) -> void:
	await get_tree().process_frame
	game.free()


func _kept_path() -> String:
	return _path.get_base_dir().path_join("kept_run.json")


func _open() -> Node:
	get_tree().paused = false
	var game: Node = auto_free((load(GAME) as PackedScene).instantiate())
	game.save_path = _path
	add_child(game)
	return game


## The hero walks to the closest enemy and fights it, one tick at a time, without waiting.
func _play(game: Node, ticks: int) -> void:
	var world := _world(game)
	_menu(game).show_screen(GameMenu.Screen.NONE)
	var simulation := world.simulation
	var enemy := simulation.actors()[1]
	world.send(SimCommand.attack(1, enemy.id))
	for tick in ticks:
		world.step()


func _leave(game: Node) -> void:
	game.get_node("RunKeeper").notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)


func _world(game: Node) -> World:
	return game.get_node("World")


func _menu(game: Node) -> GameMenu:
	return game.get_node("Menu")


func _button(game: Node, button_name: String) -> Button:
	return _menu(game).find_child(button_name, true, false)
