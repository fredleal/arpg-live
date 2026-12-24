extends GdUnitTestSuite

const SCENE := "res://tests/scenes/hero.tscn"


func test_a_click_on_the_floor_walks_the_hero_there_and_the_camera_follows() -> void:
	var runner := scene_runner(SCENE)
	var scene := runner.scene()
	var camera: IsoCamera = scene.get_node("IsoCamera")
	var hero: Hero = scene.get_node("Hero")
	await get_tree().process_frame

	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = camera.unproject_position(Vector3(1, 0, 0))
	event.pressed = true
	camera.get_viewport().push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	camera.get_viewport().push_input(event, true)
	for i in 30:
		await get_tree().physics_frame
	await get_tree().process_frame

	assert_vector(hero.position).is_equal_approx(Vector3(1, 0, 0), Vector3.ONE * 0.01)
	assert_object(camera.target).is_same(hero)
