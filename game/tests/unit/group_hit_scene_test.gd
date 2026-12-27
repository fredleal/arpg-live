extends GdUnitTestSuite
## The test scene of hits on a group: the hero reaches one, then three, then eight.

const SCENE := "res://tests/scenes/group_hit.tscn"


func after_test() -> void:
	RenderingServer.render_loop_enabled = true


func test_the_swings_reach_one_three_and_eight() -> void:
	var scene: Node = auto_free(load(SCENE).instantiate())
	(scene.get_node("FightSounds") as FightSounds).choice_path = "user://group_hit_test.cfg"
	add_child(scene)
	var world: World = scene.get_node("World")
	world.paused = true
	var reached: Array[int] = []
	world.ticked.connect(
		func(events: Array[SimEvent]) -> void:
			var count := GroupHit.reached(events, 1)
			if count:
				reached.append(count)
	)

	for tick in 240:
		world.step()

	assert_array(reached).contains_exactly([1, 3, 8])
