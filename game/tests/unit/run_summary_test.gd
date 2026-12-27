extends GdUnitTestSuite
## The summary that the published game shows at the end of a run.

const GAME := "res://features/dungeon/dungeon_game.tscn"


func test_the_time_is_in_minutes_and_seconds() -> void:
	assert_str(RunText.time(0)).is_equal("0:00.0")
	assert_str(RunText.time(3930)).is_equal("1:05.5")


func test_the_link_opens_the_dungeon_of_the_seed() -> void:
	var link := BrowserAddress.link("https://example.org/play/", -7)

	assert_str(link).is_equal("https://example.org/play/?seed=-7")
	assert_int(DungeonRun.seed_in("?seed=-7")).is_equal(-7)


func test_a_time_is_kept_only_when_it_is_the_best_of_its_seed() -> void:
	var path := _empty_path()

	assert_bool(PlayerSave.keep_time(path, 4, 600)).is_true()
	assert_bool(PlayerSave.keep_time(path, 4, 700)).is_false()
	assert_bool(PlayerSave.keep_time(path, 4, 500)).is_true()
	assert_bool(PlayerSave.keep_time(path, 5, 900)).is_true()

	assert_dict(PlayerSave.load_file(path).run_times).is_equal({4: 500, 5: 900})


func test_an_old_save_keeps_its_times_and_the_first_whole_run_is_a_new_best() -> void:
	var path := _save('{"version": 4, "best_times": {"4": 600}}')

	assert_bool(PlayerSave.keep_time(path, 4, 1800)).is_true()

	_assert_times(path, {4: 600}, {4: 1800})


func test_a_new_save_has_no_old_times() -> void:
	var path := _empty_path()

	assert_bool(PlayerSave.keep_time(path, 4, 1800)).is_true()

	_assert_times(path, {}, {4: 1800})


func test_with_both_only_whole_runs_are_compared() -> void:
	var path := _save('{"version": 5, "best_times": {"4": 600}, "run_times": {"4": 1800}}')

	assert_bool(PlayerSave.keep_time(path, 4, 1900)).is_false()
	assert_bool(PlayerSave.keep_time(path, 4, 1700)).is_true()

	_assert_times(path, {4: 600}, {4: 1700})


func test_without_a_path_no_time_is_kept() -> void:
	assert_bool(PlayerSave.keep_time("", 4, 600)).is_false()


func test_a_win_shows_the_new_best_and_a_tap_still_goes_on() -> void:
	var path := _empty_path()
	var scene := _open_game(path)
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	world.allows_developer = true
	scene.scene().start(1, 3)
	var exit := world.simulation.exit_point

	world.send(SimCommand.kill(world.simulation.exit_guard))
	world.send(SimCommand.teleport(1, exit))
	world.step()
	await scene.simulate_frames(2)

	var summary: RunSummary = scene.find_child("Summary")
	assert_bool(summary.visible).is_true()
	assert_bool((summary.find_child("Best") as Label).visible).is_true()
	assert_bool(PlayerSave.load_file(path).run_times.has(1)).is_true()
	assert_int(PlayerSave.load_file(path).last_seed).is_equal(2)
	(scene.scene().get_node("Hud") as FightHud).restart_requested.emit()
	await scene.simulate_frames(2)
	assert_bool(summary.visible).is_false()


func test_a_loss_has_no_best_time() -> void:
	var path := _empty_path()
	var scene := _open_game(path)
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	world.allows_developer = true
	scene.scene().start(5)

	world.send(SimCommand.kill(1))
	world.step()
	await scene.simulate_frames(2)

	var summary: RunSummary = scene.find_child("Summary")
	assert_bool(summary.visible).is_true()
	assert_bool((summary.find_child("Best") as Label).visible).is_false()
	assert_dict(PlayerSave.load_file(path).run_times).is_empty()


func _assert_times(path: String, old: Dictionary, whole: Dictionary) -> void:
	var save := PlayerSave.load_file(path)
	assert_str(save.set_aside).is_empty()
	assert_dict(save.best_times).is_equal(old)
	assert_dict(save.run_times).is_equal(whole)


func _save(text: String) -> String:
	var path := _empty_path()
	FileAccess.open(path, FileAccess.WRITE).store_string(text)
	return path


func _empty_path() -> String:
	var path := create_temp_dir("run_summary").path_join("player.json")
	DirAccess.remove_absolute(path)
	return path


func _open_game(path: String) -> GdUnitSceneRunner:
	var game: Node = auto_free((load(GAME) as PackedScene).instantiate())
	game.save_path = path
	game.shows_title = false
	return scene_runner(game)


func test_the_loss_test_scene_shows_a_lost_dungeon() -> void:
	var scene := scene_runner("res://tests/scenes/dungeon_loss.tscn")
	await scene.simulate_frames(2)

	var world: World = scene.find_child("World")
	assert_int(Outcome.of(world.simulation, 1)).is_equal(Outcome.Result.LOST)


## Otherwise accept would press it again instead of restarting.
func test_the_copy_button_takes_no_focus() -> void:
	var summary: Node = auto_free(load("res://features/run_summary/run_summary.tscn").instantiate())

	assert_int((summary.get_node("%Copy") as Button).focus_mode).is_equal(Control.FOCUS_NONE)
