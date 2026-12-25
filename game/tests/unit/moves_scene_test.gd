extends GdUnitTestSuite
## The test scene of the movements stops with all four of them to be seen, in both kinds of body.

const SCENE := "res://tests/scenes/moves.tscn"


func test_it_opens_paused_in_the_middle_of_the_four_movements() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	await get_tree().process_frame

	assert_bool(world.paused).is_true()
	var poses := scene.find_children("Pose", "Node3D", true, false)
	assert_int(poses.size()).is_equal(8)
	for pose: BodyPose in poses:
		assert_that(pose.transform).is_not_equal(Transform3D.IDENTITY)
		assert_bool((pose.get_parent() as Node3D).visible).is_true()
