extends GdUnitTestSuite

const VIEW := "res://features/room/floor_view.tscn"


func test_a_floor_of_60_by_60_tiles_is_two_objects() -> void:
	var rows := PackedStringArray()
	for y in 60:
		rows.append(".".repeat(60))
	rows[30] = "#".repeat(30) + ".".repeat(30)
	var view := _view()

	view.draw(FloorMap.new(Vector2i.ZERO, rows))

	assert_int(view.find_children("*", "GeometryInstance3D", true, false).size()).is_equal(2)
	assert_int(view.floor_count()).is_equal(3570)
	assert_int(view.wall_count()).is_equal(30)


func test_only_walls_that_touch_floor_are_drawn() -> void:
	var view := _view()

	view.draw(FloorMap.new(Vector2i.ZERO, PackedStringArray([".###", "####"])))

	assert_int(view.wall_count()).is_equal(3)


func test_a_cut_wall_is_lowered_and_rises_again() -> void:
	var view := _view()
	view.draw(FloorMap.new(Vector2i.ZERO, PackedStringArray([".#"])))

	view.cut([Vector2(0.9, 0.5)])
	assert_float(view.wall_height(Vector2i(1, 0))).is_equal_approx(WallCut.STUB, 0.001)

	view.cut([])
	assert_float(view.wall_height(Vector2i(1, 0))).is_equal_approx(WallCut.HEIGHT, 0.001)


func _view() -> FloorView:
	var view: FloorView = auto_free(load(VIEW).instantiate())
	add_child(view)
	return view
