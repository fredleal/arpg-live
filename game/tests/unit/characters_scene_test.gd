extends GdUnitTestSuite
## The six bodies: each has all of its parts, and the test scene stops with every move to be seen.

const SCENE := "res://tests/scenes/characters.tscn"
const BODIES: Array[String] = [
	"hero/hero", "enemy/enemy", "archer/archer", "brute/brute", "boss/boss", "healer/healer"
]


func test_every_body_has_all_limbs_and_stays_cheap_to_draw() -> void:
	for body in BODIES:
		var pose: Node = auto_free(load("res://features/%s.tscn" % body).instantiate()).get_node(
			"Pose"
		)
		var triangles := 0
		for part: MeshInstance3D in pose.get_children():
			assert_int(part.mesh.get_surface_count()).is_equal(1)
			triangles += part.mesh.get_faces().size() / 3
		assert_array(pose.get_children().map(_name_of)).contains(["Body"] + BodyPose.LIMBS.keys())
		assert_int(triangles).is_less(500)


func test_the_scene_stops_in_the_middle_of_every_move() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	await get_tree().process_frame

	assert_bool(world.paused).is_true()
	var poses := scene.find_children("Pose", "Node3D", true, false)
	assert_int(poses.size()).is_equal(6 * 5)
	for pose: BodyPose in poses:
		assert_bool((pose.get_parent() as Node3D).visible).is_true()


func test_the_gray_scene_leaves_the_light_of_other_scenes_alone() -> void:
	var scene: Node3D = auto_free(load(SCENE.replace(".tscn", "_gray.tscn")).instantiate())
	add_child(scene)
	var daylight: Node = auto_free(load("res://features/room/daylight.tscn").instantiate())

	var view: WorldEnvironment = scene.get_node("Daylight/Environment")
	assert_float(view.environment.adjustment_saturation).is_equal(0.0)
	(
		assert_bool(
			(daylight.get_node("Environment") as WorldEnvironment).environment.adjustment_enabled
		)
		. is_false()
	)


func _name_of(part: Node) -> String:
	return part.name
