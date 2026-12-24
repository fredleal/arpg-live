extends GdUnitTestSuite

const NAVIGATOR := "res://features/scene_browser/scene_navigator.tscn"
const HERO_SCENE := "res://tests/scenes/hero.tscn"
const EXAMPLE := "res://tests/scenes/example.tscn"

var _viewport: SubViewport
var _navigator: SceneNavigator
var _opened: Array[String]


func before_test() -> void:
	_viewport = auto_free(SubViewport.new())
	_viewport.size = Vector2i(1280, 720)
	add_child(_viewport)
	_navigator = load(NAVIGATOR).instantiate()
	_opened = []
	_navigator.change_scene = func(path: String) -> void: _opened.append(path)


func after_test() -> void:
	if not _navigator.is_inside_tree():
		_navigator.free()


func test_every_scene_of_the_list_shows_the_button() -> void:
	_viewport.add_child(_navigator)

	for scene_name in SceneCatalog.names():
		_navigator.show_for(SceneCatalog.path_for(scene_name))

		assert_bool(_button().is_visible_in_tree()).is_true()


func test_the_menu_does_not_show_the_button() -> void:
	_viewport.add_child(_navigator)
	_navigator.show_for(EXAMPLE)

	_navigator.show_for(SceneCatalog.START_SCENE)

	assert_bool(_button().is_visible_in_tree()).is_false()


func test_the_game_does_not_show_the_button() -> void:
	_viewport.add_child(_navigator)

	_navigator.show_for("res://features/prototype/prototype.tscn")

	assert_bool(_button().is_visible_in_tree()).is_false()


func test_the_game_runs_with_the_navigator() -> void:
	assert_object(get_tree().root.get_node_or_null("Navigator")).is_instanceof(SceneNavigator)


func test_the_button_opens_the_menu() -> void:
	_viewport.add_child(_navigator)
	_navigator.show_for(EXAMPLE)

	_button().pressed.emit()

	assert_array(_opened).contains_exactly([SceneCatalog.START_SCENE])


func test_esc_opens_the_menu() -> void:
	_viewport.add_child(_navigator)
	_navigator.show_for(EXAMPLE)

	_press_esc()

	assert_array(_opened).contains_exactly([SceneCatalog.START_SCENE])


func test_esc_does_nothing_on_the_menu() -> void:
	_viewport.add_child(_navigator)

	_press_esc()

	assert_array(_opened).is_empty()


func test_the_button_stays_in_a_corner_and_is_easy_to_tap() -> void:
	for screen: Vector2 in [Vector2(1280, 720), Vector2(390, 844)]:
		# The same scaling as `canvas_items` with `expand` and a 720 by 720 base size.
		var scale := minf(screen.x, screen.y) / 720.0
		_viewport.size = Vector2i(screen / scale)
		if not _navigator.is_inside_tree():
			_viewport.add_child(_navigator)
		_navigator.show_for(EXAMPLE)
		await get_tree().process_frame

		var rect := _button().get_global_rect()

		assert_bool(Rect2(Vector2.ZERO, _viewport.size).encloses(rect)).is_true()
		assert_float(minf(rect.size.x, rect.size.y) * scale).is_greater_equal(44.0)
		assert_bool(rect.end.x < _viewport.size.x / 3.0).is_true()
		assert_bool(rect.end.y < _viewport.size.y / 4.0).is_true()


func test_a_tap_on_the_button_never_walks_the_hero() -> void:
	var scene: Node3D = load(HERO_SCENE).instantiate()
	_viewport.add_child(scene)
	_viewport.add_child(_navigator)
	_navigator.show_for(HERO_SCENE)
	await get_tree().process_frame
	var hero: Hero = scene.get_node("Hero")
	var start := hero.position

	assert_bool(_button().is_visible_in_tree()).is_true()
	_click(_button().get_global_rect().get_center())
	for i in 10:
		await get_tree().physics_frame
	await get_tree().process_frame

	assert_vector(hero.position).is_equal(start)
	assert_array(_opened).contains_exactly([SceneCatalog.START_SCENE])


func _button() -> Button:
	return _navigator.get_node("Back")


func _press_esc() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	_viewport.push_input(event, true)


func _click(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = pressed
		_viewport.push_input(event, true)
