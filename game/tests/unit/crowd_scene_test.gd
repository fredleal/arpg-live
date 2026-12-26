extends GdUnitTestSuite
## The crowd scene: a button for each size, and the chosen number of enemies that fight.

const SCENE := "res://tests/scenes/crowd.tscn"


func test_it_opens_with_50_enemies_that_fight() -> void:
	var scene := _open()
	var world: World = scene.get_node("World")
	for tick in 600:
		world.step()

	assert_int(world.simulation.actors().size()).is_equal(50)
	assert_int(scene.get_node("Bodies").get_child_count()).is_equal(50)
	var hurt := world.simulation.actors().filter(
		func(each: SimActor) -> bool: return each.health.current < each.health.maximum
	)
	assert_int(hurt.size()).is_greater(0)


func test_one_press_changes_the_crowd() -> void:
	var scene := _open()
	var world: World = scene.get_node("World")

	for size: int in [20, 100, 200]:
		(scene.find_child("Size%d" % size, true, false) as Button).pressed.emit()
		await get_tree().process_frame

		assert_int(world.simulation.actors().size()).is_equal(size)
		assert_int(scene.get_node("Bodies").get_child_count()).is_equal(size)


func _open() -> Node3D:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	return scene
