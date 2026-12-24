extends GdUnitTestSuite

const ROOM := "res://features/room/room.tscn"
const WALLS: Array[String] = ["WallNorth", "WallSouth", "WallEast", "WallWest"]


func test_bounds_are_a_16_meter_square_centered_on_the_origin() -> void:
	var room: Room = auto_free(load(ROOM).instantiate())

	assert_that(room.bounds).is_equal(Rect2(-8, -8, 16, 16))


func test_floor_surface_covers_the_bounds_at_ground_level() -> void:
	var room: Room = auto_free(load(ROOM).instantiate())
	var box := _box_of(room, "Floor")

	assert_float(box.end.y).is_equal_approx(0.0, 0.001)
	assert_that(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)).is_equal(room.bounds)


func test_low_walls_stand_on_the_ground_just_outside_the_bounds() -> void:
	var room: Room = auto_free(load(ROOM).instantiate())

	for wall in WALLS:
		var box := _box_of(room, wall)
		var footprint := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		assert_float(box.position.y).is_equal_approx(0.0, 0.001)
		assert_float(box.size.y).is_less_equal(1.0)
		assert_bool(footprint.intersects(room.bounds)).is_false()


func test_room_has_a_light() -> void:
	var room: Room = auto_free(load(ROOM).instantiate())

	assert_object(room.get_node("Daylight/Light")).is_instanceof(DirectionalLight3D)


func _box_of(room: Room, node_name: String) -> AABB:
	var mesh: MeshInstance3D = room.get_node(node_name)
	return mesh.transform * mesh.get_aabb()
