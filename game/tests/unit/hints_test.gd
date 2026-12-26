extends GdUnitTestSuite
## The hints in a scene: one at a time, gone once done, only in the first run.

const SCENE := "res://tests/scenes/hint_walk.tscn"

var _path: String


func before_test() -> void:
	_path = create_temp_dir("hints").path_join("player.json")
	DirAccess.remove_absolute(_path)


func test_a_walk_takes_its_hint_away_and_is_kept() -> void:
	var scene := await _open()
	var hints: Hints = scene.find_child("Hints")
	assert_int(hints.shown()).is_equal(HintRules.Hint.WALK)
	var world: World = scene.find_child("World")
	world.paused = false

	world.send(SimCommand.move(1, Vector2(4, 0)))
	await scene.simulate_frames(90)

	assert_int(hints.shown()).is_equal(HintRules.NONE)
	assert_int(HintMemory.done(_path)).is_equal(HintRules.bit(HintRules.Hint.WALK))


func test_the_end_of_the_first_run_ends_the_hints_and_the_options_bring_them_back() -> void:
	var scene := await _open()
	var world: World = scene.find_child("World")
	world.allows_developer = true

	world.send(SimCommand.kill(1))
	world.step()
	await scene.simulate_frames(2)
	assert_int(HintMemory.done(_path)).is_equal(HintRules.ALL)

	var rows: MenuRows = auto_free(MenuRows.new())
	add_child(rows)
	HintMemory.add_button(rows, _path)
	(rows.get_child(0) as Button).pressed.emit()

	assert_int(HintMemory.done(_path)).is_equal(0)


func test_shown_again_mid_run_an_earlier_walk_and_dash_do_not_count() -> void:
	var scene := await _open()
	var world: World = scene.find_child("World")
	world.paused = false
	world.send(SimCommand.dash(1, Vector2.LEFT))
	world.send(SimCommand.move(1, Vector2(4, 0)))
	await scene.simulate_frames(90)

	await _show_again_from_the_pause(scene)

	assert_int(HintMemory.done(_path)).is_equal(0)
	assert_int((scene.find_child("Hints") as Hints).shown()).is_equal(HintRules.Hint.WALK)


func test_shown_again_on_the_end_screen_they_stay_back() -> void:
	var scene := await _open()
	var world: World = scene.find_child("World")
	world.allows_developer = true
	world.send(SimCommand.kill(1))
	world.step()
	await scene.simulate_frames(2)

	await _show_again_from_the_pause(scene)

	assert_int(HintMemory.done(_path)).is_equal(0)


func test_a_paused_game_shows_no_hint() -> void:
	var scene := await _open()
	var hints: Hints = scene.find_child("Hints")

	get_tree().paused = true
	hints._process(0.0)
	var during := hints.shown()
	get_tree().paused = false

	assert_int(during).is_equal(HintRules.NONE)


func _open() -> GdUnitSceneRunner:
	var scene := scene_runner(SCENE)
	(scene.find_child("Hints") as Hints).path = _path
	await scene.simulate_frames(3)
	return scene


## As the options do it: the tree stands still while the memory is cleared.
func _show_again_from_the_pause(scene: GdUnitSceneRunner) -> void:
	var hints: Hints = scene.find_child("Hints")
	get_tree().paused = true
	hints._process(0.0)
	HintMemory.keep(0, _path)
	get_tree().paused = false
	await scene.simulate_frames(3)
