extends GdUnitTestSuite

const START_SCENE := "res://tests/scenes/start.tscn"
const MAIN_SCENE := "res://features/prototype/prototype.tscn"


func test_the_game_opens_in_the_prototype() -> void:
	assert_str(ProjectSettings.get_setting("application/run/main_scene")).is_equal(MAIN_SCENE)


func test_start_scene_has_an_opaque_full_screen_background() -> void:
	var scene: Control = auto_free(load(START_SCENE).instantiate())
	var background: ColorRect = scene.get_node("Background")

	assert_float(background.color.a).is_equal(1.0)
	assert_float(background.anchor_right).is_equal(1.0)
	assert_float(background.anchor_bottom).is_equal(1.0)


func test_start_scene_shows_the_game_title() -> void:
	var scene: Control = auto_free(load(START_SCENE).instantiate())
	var title: Label = scene.get_node("Title")

	assert_str(title.text).is_equal("ARPG Live")
	assert_bool(title.visible).is_true()


func test_start_scene_background_is_dark_green() -> void:
	var scene: Control = auto_free(load(START_SCENE).instantiate())
	var background: ColorRect = scene.get_node("Background")

	assert_that(background.color).is_equal(Color(0.1, 0.27, 0.18, 1))


func test_start_scene_shows_the_version_of_the_game() -> void:
	var scene: Control = auto_free(load(START_SCENE).instantiate())
	add_child(scene)

	var version: String = ProjectSettings.get_setting("application/config/version", "")
	var shape := RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$")
	assert_object(shape.search(version)).is_not_null()
	assert_str((scene.get_node("Version") as Label).text).is_equal("v" + version)


func test_start_scene_lists_one_button_per_test_scene() -> void:
	var scene: Control = auto_free(load(START_SCENE).instantiate())
	add_child(scene)

	var buttons := scene.get_node("SceneList/Scenes").get_children()
	var labels := buttons.map(func(b: Button) -> String: return b.text)

	assert_array(labels).contains_exactly(Array(SceneCatalog.names()))


func test_pressing_a_button_opens_its_scene() -> void:
	var scene: Control = auto_free(load(START_SCENE).instantiate())
	var opened: Array[String] = []
	scene.open_scene = func(path: String) -> void: opened.append(path)
	add_child(scene)

	scene.get_node("SceneList/Scenes/example").pressed.emit()

	assert_array(opened).contains_exactly(["res://tests/scenes/example.tscn"])


func test_interface_has_a_square_base_size_that_expands_to_the_screen() -> void:
	assert_int(_setting("display/window/size/viewport_width")).is_equal(720)
	assert_int(_setting("display/window/size/viewport_height")).is_equal(720)
	assert_str(_setting("display/window/stretch/mode")).is_equal("canvas_items")
	assert_str(_setting("display/window/stretch/aspect")).is_equal("expand")


func test_desktop_window_opens_at_1280_by_720() -> void:
	assert_int(_setting("display/window/size/window_width_override")).is_equal(1280)
	assert_int(_setting("display/window/size/window_height_override")).is_equal(720)


func test_buttons_are_visible_and_easy_to_tap_in_a_390_by_844_screen() -> void:
	var screen := Vector2(390, 844)
	var base := Vector2(
		_setting("display/window/size/viewport_width"),
		_setting("display/window/size/viewport_height")
	)
	# What `canvas_items` with `expand` does: scale to fit the base size, then show more.
	var scale := minf(screen.x / base.x, screen.y / base.y)
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(screen / scale)
	add_child(viewport)
	var scene: Control = load(START_SCENE).instantiate()
	scene.open_scene = func(_path: String) -> void: pass
	viewport.add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame

	var list: ScrollContainer = scene.get_node("SceneList")
	var buttons := scene.get_node("SceneList/Scenes").get_children()
	assert_array(buttons).is_not_empty()
	for button: Button in buttons:
		# The list scrolls, so more scenes than fit on the screen are still reachable.
		list.ensure_control_visible(button)
		await get_tree().process_frame
		var rect := button.get_global_rect()
		# Scrolling stops at whole units, so the last button can stick out by less than one.
		assert_bool(Rect2(Vector2.ZERO, viewport.size).grow(1.0).encloses(rect)).is_true()
		# 44 points is the usual smallest comfortable touch target.
		assert_float(rect.size.y * scale).is_greater_equal(44.0)


func _setting(setting: String) -> Variant:
	return ProjectSettings.get_setting(setting)
