extends GdUnitTestSuite
## The gray scene shows every warning at once, and its large version writes larger.


func after_test() -> void:
	TextSize.apply(get_tree(), false)


func test_every_warning_is_shown_at_once() -> void:
	var scene := scene_runner("res://tests/scenes/signs_gray.tscn")
	await scene.simulate_frames(2)

	for part: String in Enemy.PARTS:
		var shown := scene.scene().find_children(part, "Node3D", true, false).filter(
			func(each: Node3D) -> bool: return each.visible
		)
		assert_int(shown.size()).override_failure_message(part).is_greater(0)


func test_the_large_scene_writes_larger() -> void:
	var scene := scene_runner("res://tests/scenes/signs_large.tscn")
	await scene.simulate_frames(2)

	var title: Label = scene.scene().find_child("Title", true, false)
	assert_int(title.get_theme_font_size("font_size")).is_equal(28)
