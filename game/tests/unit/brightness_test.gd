extends GdUnitTestSuite
## The brightness option of the player: kept, applied, chosen with a button and seen in the game.


func after_test() -> void:
	Brightness.high = false
	get_tree().paused = false


func test_the_brightness_choice_is_kept_and_applied() -> void:
	var path := create_temp_dir("brightness").path_join("player.json")
	var options := GameOptions.new()
	options.bright = true
	options.keep(path)

	var kept := GameOptions.load_from(path)
	kept.apply("")

	assert_bool(kept.bright).is_true()
	assert_bool(Brightness.high).is_true()


func test_the_button_of_the_options_changes_the_brightness() -> void:
	var options := GameOptions.new()
	var title: Label = auto_free(Label.new())
	var grid: OptionGrid = auto_free(OptionGrid.new(options, "user://unused.json", title))
	add_child(grid)

	(grid.get_node("Brightness") as Button).pressed.emit()

	assert_bool(options.bright).is_true()


## The square of the town has the light of the dungeon, so the option reaches it too.
func test_the_option_lifts_the_shadows_of_the_town() -> void:
	var game: Node = auto_free(load("res://features/dungeon/dungeon_game.tscn").instantiate())
	game.save_path = create_temp_dir("town_bright").path_join("player.json")
	var runner := scene_runner(game)
	await runner.simulate_frames(2)
	(game.get_node("Menu") as GameMenu).play(game._on_play.bind(""))
	Brightness.high = true
	await runner.simulate_frames(2)

	assert_bool((game.get_node("Town") as Town).is_open()).is_true()
	var world: WorldEnvironment = game.get_node("DungeonLight/Environment")
	assert_float(world.environment.ambient_light_energy).is_equal_approx(
		Brightness.HIGH_AMBIENT, 0.001
	)
