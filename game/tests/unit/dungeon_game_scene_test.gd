extends GdUnitTestSuite
## The published game: a dungeon that is won at its exit and lost by dying.

const GAME := "res://features/dungeon/dungeon_game.tscn"
const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")


func test_the_game_opens_in_the_dungeon() -> void:
	assert_str(ProjectSettings.get_setting("application/run/main_scene")).is_equal(GAME)


func test_reaching_the_exit_pauses_and_the_next_tap_gives_a_new_dungeon() -> void:
	var scene := scene_runner(GAME)
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	world.allows_developer = true
	scene.scene().start(1)

	world.send(SimCommand.teleport(1, DungeonGenerator.generate(RULES, 1).exit))
	world.step()
	await scene.simulate_frames(2)

	assert_bool(world.paused).is_true()
	assert_bool((scene.find_child("End") as Button).visible).is_true()
	(scene.scene().get_node("Hud") as FightHud).restart_requested.emit()
	await scene.simulate_frames(2)
	assert_int(world.simulation.seed_value).is_equal(2)
	assert_bool(world.paused).is_false()
	assert_bool((scene.find_child("End") as Button).visible).is_false()


func test_dying_offers_the_same_dungeon_again() -> void:
	var scene := scene_runner(GAME)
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
	assert_int(world.simulation.seed_value).is_equal(5)
	assert_int(world.simulation.actor(1).health.current).is_greater(0)


func test_the_end_test_scene_shows_a_won_dungeon() -> void:
	var scene := scene_runner("res://tests/scenes/dungeon_end.tscn")
	await scene.simulate_frames(2)

	var world: World = scene.find_child("World")
	assert_int(Outcome.of(world.simulation, 1)).is_equal(Outcome.Result.WON)
