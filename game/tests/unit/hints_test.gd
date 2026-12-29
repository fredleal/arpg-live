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
	assert_str(hints.shown()).is_equal("WALK")
	var world: World = scene.find_child("World")
	world.paused = false

	world.send(SimCommand.move(1, Vector2(4, 0)))
	await scene.simulate_frames(90)

	assert_str(hints.shown()).is_equal(HintRules.NONE)
	assert_int(HintMemory.load_times(_path)["WALK"]).is_equal(HintMemory.LEARNED)


func test_the_end_of_a_run_changes_nothing() -> void:
	var scene := await _open()
	var world: World = scene.find_child("World")
	world.allows_developer = true

	world.send(SimCommand.kill(1))
	world.step()
	await scene.simulate_frames(2)

	assert_dict(HintMemory.load_times(_path)).is_empty()


func test_a_hint_closed_twice_is_over() -> void:
	for times in [1, HintMemory.LEARNED]:
		var scene := await _open()
		var hints: Hints = scene.find_child("Hints")
		assert_str(hints.shown()).is_equal("WALK")

		hints.close()
		await scene.simulate_frames(2)

		assert_str(hints.shown()).is_equal(HintRules.NONE)
		assert_int(HintMemory.load_times(_path)["WALK"]).is_equal(times)

	var last := await _open()
	assert_str((last.find_child("Hints") as Hints).shown()).is_equal(HintRules.NONE)


func test_the_options_bring_the_hints_back() -> void:
	HintMemory.keep("WALK", HintMemory.LEARNED, _path)
	var rows: MenuRows = auto_free(MenuRows.new())
	add_child(rows)
	HintMemory.add_button(rows, _path)

	(rows.get_child(0) as Button).pressed.emit()

	assert_int(HintMemory.load_times(_path)["WALK"]).is_equal(0)


func test_shown_again_mid_run_an_earlier_walk_and_dash_do_not_count() -> void:
	var scene := await _open()
	var world: World = scene.find_child("World")
	world.paused = false
	world.send(SimCommand.dash(1, Vector2.LEFT))
	world.send(SimCommand.move(1, Vector2(4, 0)))
	await scene.simulate_frames(90)

	await _show_again_from_the_pause(scene)

	assert_int(HintMemory.load_times(_path)["WALK"]).is_equal(0)
	assert_str((scene.find_child("Hints") as Hints).shown()).is_equal("WALK")


func test_each_new_hint_shows_in_its_scene() -> void:
	var expected := {"dash": "DASH", "skill": "SKILL", "opened": "OPENED_parry", "exit": "EXIT"}
	for name: String in expected:
		var scene := scene_runner("res://tests/scenes/hint_%s.tscn" % name)
		var hints: Hints = scene.find_child("Hints")
		await scene.simulate_frames(5)

		assert_str(hints.shown()).override_failure_message(name).is_equal(expected[name])


func test_a_paused_game_shows_no_hint() -> void:
	var scene := await _open()
	var hints: Hints = scene.find_child("Hints")

	get_tree().paused = true
	hints._process(0.0)
	var during := hints.shown()
	get_tree().paused = false

	assert_str(during).is_equal(HintRules.NONE)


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
	HintMemory.forget(_path)
	get_tree().paused = false
	await scene.simulate_frames(3)


func test_the_roll_hint_stays_three_seconds_after_the_warning() -> void:
	var scene := scene_runner("res://tests/scenes/hint_dash.tscn")
	await scene.simulate_frames(5)
	var hints: Hints = scene.find_child("Hints")
	var world: World = scene.find_child("World")
	var enemy := world.simulation.actor(2)
	assert_str(hints.shown()).is_equal("DASH")

	await _step_without_a_warning(scene, world, enemy, 3 * Simulation.TICKS_PER_SECOND - 10)
	assert_str(hints.shown()).is_equal("DASH")
	await _step_without_a_warning(scene, world, enemy, 20)

	assert_str(hints.shown()).is_not_equal("DASH")


func test_on_touch_the_button_that_the_hint_names_shows_its_number() -> void:
	var scene := scene_runner("res://tests/scenes/hint_opened.tscn")
	var hints: Hints = scene.find_child("Hints")
	var bar: HeroSkills = auto_free(load("res://features/skill/skill_bar.tscn").instantiate())
	bar.orders = scene.find_child("HeroOrders")
	(scene.scene() as Node).add_child(bar)
	hints.skills = bar

	hints._input(InputEventScreenTouch.new())
	bar._input(InputEventScreenTouch.new())
	await scene.simulate_frames(5)

	# The parry is the third skill.
	assert_str((bar.get_child(2) as SkillButton).key).is_equal("3")
	assert_str((bar.get_child(0) as SkillButton).key).is_empty()
	# The touch layout draws no letter of a key, but the hint points to this number.
	for slot in 4:
		(bar.get_child(slot) as SkillButton).touch = true
	assert_str((bar.get_child(2) as SkillButton).drawn_key()).is_equal("3")


func test_the_touch_layout_draws_no_letter_of_a_key() -> void:
	var button: SkillButton = auto_free(SkillButton.new())
	button.key = "Q"
	assert_str(button.drawn_key()).is_equal("Q")

	button.touch = true

	assert_str(button.drawn_key()).is_empty()


func _step_without_a_warning(
	scene: GdUnitSceneRunner, world: World, enemy: SimActor, ticks: int
) -> void:
	for tick in ticks:
		# Off the screen to a side, where it takes no room from the hint.
		enemy.position = Vector2(15, -15)
		enemy.preparing = 0
		world.step()
	await scene.simulate_frames(2)
