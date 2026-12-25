extends GdUnitTestSuite

## The buttons of the developer panel that create situations.

const SCENE := "res://features/prototype/prototype.tscn"

var _scene: Node
var _panel: DeveloperPanel
var _world: World


func before_test() -> void:
	_scene = scene_runner(SCENE).scene()
	await get_tree().process_frame
	await get_tree().process_frame
	_world = _scene.get_node("World")
	_world.paused = true
	_panel = _world.find_children("*", "CanvasLayer", false, false)[0]
	await _click(_panel.get_node("Toggle"))


func test_invincibility_goes_on_and_off() -> void:
	await _press("GodOn")
	assert_bool(_hero().invincible).is_true()

	await _press("GodOff")
	assert_bool(_hero().invincible).is_false()


func test_kill_and_heal_are_about_the_chosen_actor() -> void:
	await _press("Target")
	assert_str(_button("Target").text).is_equal("Actor #2")
	_world.simulation.actor(2).health.apply_damage(7)

	await _press("Heal")
	assert_int(_world.simulation.actor(2).health.current).is_equal(30)

	await _press("Kill")
	assert_bool(_world.simulation.actor(2).health.is_dead()).is_true()
	assert_bool(_hero().health.is_dead()).is_false()


func test_the_choice_of_actor_goes_round() -> void:
	await _press("Target")
	await _press("Target")

	assert_str(_button("Target").text).is_equal("Actor #1")


func test_a_tap_on_the_floor_teleports_without_ordering_a_walk() -> void:
	await _press("Teleport")
	await _tap(Vector2(-2, -1))

	assert_vector(_hero().position).is_equal_approx(Vector2(-2, -1), Vector2.ONE * 0.05)
	assert_int(_hero().order).is_equal(SimActor.Order.NONE)
	assert_bool(_button("Teleport").button_pressed).is_false()


func test_a_tap_outside_the_room_goes_to_the_nearest_point_inside() -> void:
	var bounds := _world.simulation.bounds
	await _press("Teleport")
	await _tap(Vector2(bounds.position.x - 0.5, -3))

	assert_float(_hero().position.x).is_equal_approx(bounds.position.x, 0.001)


func test_a_tap_on_the_floor_adds_an_enemy_that_hunts_the_hero_and_is_drawn() -> void:
	await _press("Enemy")
	await _tap(Vector2(-2, -1))

	var added := _world.simulation.actor(3)
	assert_int(added.prey).is_equal(1)
	var bodies := _panel.get_node("Bodies").get_children()
	assert_int(bodies.size()).is_equal(1)
	assert_vector(bodies[0].position).is_equal_approx(Vector3(-2, 0, -1), Vector3.ONE * 0.1)


func test_a_dead_or_forgotten_enemy_is_not_drawn() -> void:
	await _press("Enemy")
	await _tap(Vector2(-2, -1))
	var bodies: Node = _panel.get_node("Bodies")
	_world.send(SimCommand.kill(3))
	# Long enough to fall.
	for i in 60:
		_world.step()
	await get_tree().process_frame
	assert_bool(bodies.get_child(0).visible).is_false()

	_scene.get_node("Hud").restart_requested.emit()
	await get_tree().process_frame

	assert_int(bodies.get_child_count()).is_equal(0)


func test_closing_the_panel_gives_the_floor_back_to_the_game() -> void:
	await _press("Teleport")
	await _click(_panel.get_node("Toggle"))

	await _tap(Vector2(-2, -1))

	assert_bool(_panel.get_node("Picker").visible).is_false()
	assert_int(_hero().order).is_equal(SimActor.Order.MOVE)


func test_only_one_floor_button_is_armed_at_a_time() -> void:
	await _click(_button("Teleport"))
	await _click(_button("Enemy"))

	assert_bool(_button("Teleport").button_pressed).is_false()
	assert_bool(_button("Enemy").button_pressed).is_true()


func _hero() -> SimActor:
	return _world.simulation.actor(1)


func _button(button_name: String) -> Button:
	return _panel.get_node("Panel/Rows/Situation/" + button_name)


## Clicks a button and runs the tick that obeys its command.
func _press(button_name: String) -> void:
	await _click(_button(button_name))
	_world.step()
	await get_tree().process_frame


## Taps the floor at this point of the room and runs one tick.
func _tap(on_floor: Vector2) -> void:
	var camera := _scene.get_viewport().get_camera_3d()
	await _click_at(camera.unproject_position(Vector3(on_floor.x, 0, on_floor.y)))
	_world.step()
	await get_tree().process_frame


func _click(control: Control) -> void:
	await _click_at(control.get_global_rect().get_center())


func _click_at(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = pressed
		_scene.get_viewport().push_input(event, true)
	await get_tree().process_frame
