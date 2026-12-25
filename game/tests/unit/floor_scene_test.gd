extends GdUnitTestSuite

const SCENE := "res://tests/scenes/floor.tscn"


func test_the_walls_in_front_of_the_hero_and_the_enemy_are_cut_down() -> void:
	var scene := scene_runner(SCENE)
	await scene.simulate_frames(2)

	var view: FloorView = scene.find_child("FloorView")

	assert_float(view.wall_height(Vector2i(6, 5))).is_equal_approx(WallCut.STUB, 0.001)
	assert_float(view.wall_height(Vector2i(4, 5))).is_equal_approx(WallCut.STUB, 0.001)
	assert_float(view.wall_height(Vector2i(8, 3))).is_equal_approx(WallCut.HEIGHT, 0.001)


func test_a_tap_on_a_wall_sends_the_hero_to_the_floor_nearest_to_it() -> void:
	var scene := scene_runner(SCENE)
	await scene.simulate_frames(2)
	var camera: IsoCamera = scene.find_child("IsoCamera")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = camera.unproject_position(Vector3(8.4, WallCut.HEIGHT, 3.6))

	(scene.find_child("PointerMove") as PointerMove).handle(press)
	# Drawn frames do not have to bring a tick on a busy machine.
	var world: World = scene.find_child("World")
	world.step()

	var target := world.simulation.actor(1).order_point
	assert_vector(target).is_equal_approx(Vector2(8, 3.6), Vector2.ONE * 0.05)
