extends GdUnitTestSuite
## The sign of the exit keeps off the parts of the screen that others use.


func test_the_sign_keeps_off_all_of_them_together() -> void:
	var marker: ExitMarker = auto_free(
		load("res://features/dungeon/exit_marker.tscn").instantiate()
	)
	add_child(marker)
	marker.hide()
	marker.set_process(false)
	marker.avoid = [_box(Rect2(500, 500, 200, 200)), _box(Rect2(500, 350, 200, 100))]
	var corner := marker._clear_of(Vector2(600, 380))
	for box: Control in marker.avoid:
		var covered := Rect2(corner, Vector2(84, 40)).intersects(box.get_global_rect())
		assert_bool(covered).is_false()


func _box(area: Rect2) -> Control:
	var box: Control = auto_free(Control.new())
	add_child(box)
	box.position = area.position
	box.size = area.size
	return box
