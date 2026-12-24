extends GdUnitTestSuite

const SCENE := "res://tests/scenes/walk_around.tscn"


func test_every_way_keeps_to_the_floor_and_ends_where_it_can() -> void:
	var scene: Control = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var map := FloorMap.new(Vector2i.ZERO, PackedStringArray(scene.FLOOR))

	for way: PackedVector2Array in scene.ways:
		for point in way:
			assert_bool(map.is_floor(point)).is_true()
	assert_vector(scene.ways[0][-1]).is_equal(Vector2(6.5, 3.5))
	assert_vector(scene.ways[1][-1]).is_equal(Vector2(11.5, 1.5))
	assert_vector(scene.ways[2][-1]).is_not_equal(Vector2(14.5, 7.5))
