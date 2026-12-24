extends GdUnitTestSuite

const CAMERA := "res://features/room/iso_camera.tscn"
const SCREEN := Vector2i(1280, 720)
const PHONE := Vector2i(2340, 1080)
# The floor plus the walls around it.
const ROOM_BOX := AABB(Vector3(-8.5, 0, -8.5), Vector3(17, 1, 17))


func test_camera_is_orthographic_at_the_isometric_angle() -> void:
	var camera := _camera_in(SCREEN)

	assert_int(camera.projection).is_equal(Camera3D.PROJECTION_ORTHOGONAL)
	assert_float(camera.rotation_degrees.x).is_equal_approx(-35.264, 0.001)
	assert_float(camera.rotation_degrees.y).is_equal_approx(45.0, 0.001)
	assert_float(camera.rotation_degrees.z).is_equal_approx(0.0, 0.001)


func test_one_meter_has_the_same_length_on_both_ground_axes() -> void:
	var camera := _camera_in(SCREEN)
	var origin := camera.unproject_position(Vector3.ZERO)
	var along_x := camera.unproject_position(Vector3.RIGHT) - origin
	var along_z := camera.unproject_position(Vector3.BACK) - origin

	assert_float(along_x.length()).is_equal_approx(along_z.length(), 0.01)
	assert_float(along_x.length()).is_greater(0.0)


func test_without_a_target_the_room_center_is_in_the_middle_of_the_screen() -> void:
	var camera := _camera_in(SCREEN)

	_assert_in_the_middle(camera, Vector3.ZERO, SCREEN)


func test_follows_its_target() -> void:
	var camera := _camera_in(SCREEN)
	var target: Node3D = auto_free(Node3D.new())
	camera.get_viewport().add_child(target)
	camera.target = target

	target.position = Vector3(3, 0, -2)
	await get_tree().process_frame
	await get_tree().process_frame

	_assert_in_the_middle(camera, target.position, SCREEN)


func test_returns_to_the_room_center_when_the_target_is_freed() -> void:
	var camera := _camera_in(SCREEN)
	var target := Node3D.new()
	camera.get_viewport().add_child(target)
	target.position = Vector3(3, 0, -2)
	camera.target = target
	camera.update_position()

	target.free()
	camera.update_position()

	_assert_in_the_middle(camera, Vector3.ZERO, SCREEN)


func test_the_whole_room_is_visible_at_1280_by_720() -> void:
	_assert_whole_room_is_visible(SCREEN)


func test_the_whole_room_is_visible_in_a_phone_held_sideways() -> void:
	_assert_whole_room_is_visible(PHONE)


func _camera_in(size: Vector2i) -> IsoCamera:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = size
	add_child(viewport)
	var camera: IsoCamera = load(CAMERA).instantiate()
	viewport.add_child(camera)
	return camera


func _assert_in_the_middle(camera: IsoCamera, point: Vector3, size: Vector2i) -> void:
	var on_screen := camera.unproject_position(point)

	assert_vector(on_screen).is_equal_approx(Vector2(size) / 2.0, Vector2(0.5, 0.5))


func _assert_whole_room_is_visible(size: Vector2i) -> void:
	var camera := _camera_in(size)
	var screen := Rect2(Vector2.ZERO, Vector2(size))

	for corner in 8:
		var point := ROOM_BOX.get_endpoint(corner)
		assert_bool(screen.has_point(camera.unproject_position(point))).is_true()
