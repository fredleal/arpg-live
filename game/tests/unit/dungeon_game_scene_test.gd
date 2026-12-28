extends GdUnitTestSuite
## The published game: a dungeon that is won at its exit and lost by dying.

const GAME := "res://features/dungeon/dungeon_game.tscn"


func test_the_game_opens_in_the_dungeon() -> void:
	assert_str(ProjectSettings.get_setting("application/run/main_scene")).is_equal(GAME)


func test_a_loss_and_a_reload_keep_what_the_hero_wore() -> void:
	var path := _empty_path()
	var save := PlayerSave.new()
	save.last_seed = 4
	save.worn = [load("res://features/loot/padded_coat.tres")]
	save.save_file(path)
	var scene := _open_game(path)
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	world.allows_developer = true
	scene.scene().start(4)

	world.send(SimCommand.kill(1))
	world.step()
	(scene.scene().get_node("Hud") as FightHud).restart_requested.emit()
	await scene.simulate_frames(2)
	_enter_the_church(scene.scene())
	await scene.simulate_frames(2)

	assert_int(world.simulation.seed_value).is_equal(4)
	assert_bool(world.simulation.actor(1).worn.has(Item.Kind.ARMOR)).is_true()
	assert_str(StateHash.text(Recording.replay(_recording_of(world), DataCheck.new()))).contains(
		"worn 1 armor Padded coat"
	)


func test_reaching_the_exit_pauses_and_the_next_tap_gives_a_new_dungeon() -> void:
	var path := _empty_path()
	var scene := _open_game(path)
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	world.allows_developer = true
	scene.scene().start(1, 3)

	world.send(SimCommand.kill(world.simulation.exit_guard))
	world.send(SimCommand.teleport(1, world.simulation.exit_point))
	world.step()
	await scene.simulate_frames(2)

	assert_bool(world.paused).is_true()
	assert_bool((scene.find_child("End") as Button).visible).is_true()
	(scene.scene().get_node("Hud") as FightHud).restart_requested.emit()
	await scene.simulate_frames(2)
	_enter_the_church(scene.scene())
	await scene.simulate_frames(2)
	assert_int(world.simulation.seed_value).is_equal(2)
	assert_bool(world.paused).is_false()
	assert_bool((scene.find_child("End") as Button).visible).is_false()
	assert_int(PlayerSave.load_file(path).last_seed).is_equal(2)


func test_dying_offers_the_same_dungeon_again() -> void:
	var scene := _open_game(_empty_path())
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	world.allows_developer = true
	scene.scene().start(5)

	world.send(SimCommand.kill(1))
	world.step()
	await scene.simulate_frames(2)

	assert_bool((scene.find_child("End") as Button).visible).is_true()
	(scene.scene().get_node("Hud") as FightHud).restart_requested.emit()
	await scene.simulate_frames(2)
	_enter_the_church(scene.scene())
	await scene.simulate_frames(2)
	assert_int(world.simulation.seed_value).is_equal(5)
	assert_int(world.simulation.actor(1).health.current).is_greater(0)


func test_the_end_test_scene_shows_a_won_dungeon() -> void:
	var scene := scene_runner("res://tests/scenes/dungeon_end.tscn")
	await scene.simulate_frames(2)

	var world: World = scene.find_child("World")
	assert_int(Outcome.of(world.simulation, 1)).is_equal(Outcome.Result.WON)


## Back in the square after a run: through the door into the next one.
func _enter_the_church(game: Node) -> void:
	(game.get_node("Town") as Town).entered.emit()


func _empty_path() -> String:
	var path := create_temp_dir("dungeon_game").path_join("player.json")
	DirAccess.remove_absolute(path)
	return path


func _open_game(path: String) -> GdUnitSceneRunner:
	var game: Node = auto_free((load(GAME) as PackedScene).instantiate())
	game.save_path = path
	game.shows_title = false
	return scene_runner(game)


func _recording_of(world: World) -> Dictionary:
	world.record()
	return world.recording()
