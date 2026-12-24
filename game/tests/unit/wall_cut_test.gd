extends GdUnitTestSuite


func test_a_wall_in_front_of_a_body_covers_it() -> void:
	var covering := WallCut.covering(_map(["...", "...", "..#"]), Vector2(1.5, 1.5))

	assert_array(covering).contains([Vector2i(2, 2)])


func test_a_wall_behind_a_body_does_not_cover_it() -> void:
	var covering := WallCut.covering(_map(["#..", "...", "..."]), Vector2(1.2, 1.2))

	assert_array(covering).is_empty()


func test_a_wall_far_in_front_does_not_cover() -> void:
	var rows := ["....", "....", "....", "...#"]

	assert_array(WallCut.covering(_map(rows), Vector2(0.5, 0.5))).is_empty()


func test_a_wall_to_the_screen_side_does_not_cover() -> void:
	var rows := ["....#", ".....", ".....", ".....", "....."]

	assert_array(WallCut.covering(_map(rows), Vector2(1.5, 2.5))).is_empty()


func test_a_ray_onto_a_wall_top_hits_the_wall() -> void:
	var map := _map(["...", ".#.", "..."])

	var hit := WallCut.pick(map, [], Vector2(0.5, 0.5))

	assert_vector(hit).is_equal_approx(Vector2(1.5, 1.5), Vector2.ONE * 0.05)


func test_a_ray_passes_over_a_lowered_wall() -> void:
	var map := _map(["...", ".#.", "..."])
	var lowered: Array[Vector2i] = [Vector2i(1, 1)]

	var hit := WallCut.pick(map, lowered, Vector2(0.5, 0.5))

	assert_vector(hit).is_equal_approx(Vector2(0.5, 0.5), Vector2.ONE * 0.05)


func test_a_ray_onto_floor_ends_on_the_floor() -> void:
	var hit := WallCut.pick(_map(["...", "...", "..."]), [], Vector2(1.5, 1.5))

	assert_vector(hit).is_equal_approx(Vector2(1.5, 1.5), Vector2.ONE * 0.05)


func _map(rows: Array) -> FloorMap:
	return FloorMap.new(Vector2i.ZERO, PackedStringArray(rows))
