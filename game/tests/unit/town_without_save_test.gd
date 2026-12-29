extends GdUnitTestSuite
## The town in the test scenes made of the game, which keep no run.


func test_a_loss_in_a_test_scene_made_of_the_game_keeps_no_run() -> void:
	var scene := load("res://tests/scenes/dungeon_walk.tscn") as PackedScene
	var runner := scene_runner(auto_free(scene.instantiate()) as Node)
	await runner.simulate_frames(2)
	var world: World = runner.scene().get_node("World")
	assert_object(runner.get_property("_keeper")).is_null()

	world.send(SimCommand.kill(Outcome.HERO))
	world.step()
	await runner.simulate_frames(2)

	assert_int(Outcome.of(world.simulation, Outcome.HERO)).is_equal(Outcome.Result.LOST)
