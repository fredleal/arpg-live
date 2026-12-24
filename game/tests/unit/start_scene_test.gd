extends GdUnitTestSuite

const START_SCENE := "res://tests/scenes/start.tscn"


func test_start_scene_is_the_main_scene() -> void:
	assert_str(ProjectSettings.get_setting("application/run/main_scene")).is_equal(START_SCENE)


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
