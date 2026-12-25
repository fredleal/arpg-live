extends GdUnitTestSuite

const START_SCENE := "res://tests/scenes/start.tscn"
const END_SCENE := "res://tests/scenes/prototype_end.tscn"


func after_test() -> void:
	for keycode: Key in [KEY_S, KEY_SPACE]:
		DeviceInput.key(keycode, false)
	DeviceInput.pad(JOY_BUTTON_A, false)
	DeviceInput.stick(Vector2.ZERO)


func test_the_menu_selects_its_first_scene_and_shows_it() -> void:
	var scene := await _menu([])

	var first: Button = scene.get_node("SceneList/Scenes").get_child(0)

	assert_bool(first.has_focus()).is_true()
	assert_bool(first.has_theme_stylebox_override("focus")).is_true()


func test_keys_the_pad_and_the_stick_move_the_selection_and_open_it() -> void:
	var opened: Array[String] = []
	await _menu(opened)

	DeviceInput.key(KEY_S, true)
	DeviceInput.key(KEY_S, false)
	DeviceInput.pad(JOY_BUTTON_DPAD_DOWN, true)
	DeviceInput.pad(JOY_BUTTON_DPAD_DOWN, false)
	# A stick sends many events while it is held: they are one step.
	for push in 3:
		DeviceInput.stick(Vector2(0, 0.9 + 0.03 * push))
	DeviceInput.pad(JOY_BUTTON_A, true)
	DeviceInput.pad(JOY_BUTTON_A, false)

	assert_array(opened).contains_exactly([SceneCatalog.path_for(SceneCatalog.names()[3])])


func test_the_end_message_is_selected_and_restarts_with_a_key_or_a_button() -> void:
	for device: Callable in [_tap_space, _tap_a]:
		var hud: FightHud = scene_runner(END_SCENE).scene().get_node("Hud")
		await get_tree().process_frame
		var restarts := []
		hud.restart_requested.connect(func() -> void: restarts.append(true))

		assert_bool(hud.get_node("End").has_focus()).is_true()
		hud.set_process(false)
		device.call()
		assert_int(restarts.size()).is_equal(0)
		hud.advance(FightHud.DEAF_SECONDS)
		device.call()
		assert_int(restarts.size()).is_equal(1)


func test_the_pad_goes_back_to_the_menu_like_esc() -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_B
	event.pressed = true

	assert_bool(event.is_action_pressed("ui_cancel")).is_true()


func _menu(opened: Array) -> Node:
	var scene: Control = load(START_SCENE).instantiate()
	scene.open_scene = func(path: String) -> void: opened.append(path)
	add_child(auto_free(scene))
	await get_tree().process_frame
	return scene


func _tap_space() -> void:
	DeviceInput.key(KEY_SPACE, true)
	DeviceInput.key(KEY_SPACE, false)


func _tap_a() -> void:
	DeviceInput.pad(JOY_BUTTON_A, true)
	DeviceInput.pad(JOY_BUTTON_A, false)
