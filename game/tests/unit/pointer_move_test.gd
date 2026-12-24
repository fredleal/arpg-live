extends GdUnitTestSuite

const CAMERA := "res://features/room/iso_camera.tscn"
const SCREEN := Vector2i(1280, 720)


class SpyOrders:
	extends HeroOrders

	var sent: Array[Vector2] = []

	func move_to(point: Vector2) -> void:
		sent.append(point)


var _camera: IsoCamera
var _orders: SpyOrders
var _pointer: PointerMove


func before_test() -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = SCREEN
	add_child(viewport)
	_camera = load(CAMERA).instantiate()
	viewport.add_child(_camera)
	_orders = auto_free(SpyOrders.new())
	_pointer = auto_free(PointerMove.new())
	_pointer.camera = _camera
	_pointer.orders = _orders


func test_a_point_on_the_screen_becomes_the_point_on_the_floor_under_it() -> void:
	for floor_point: Vector2 in [Vector2.ZERO, Vector2(3, -2), Vector2(-7, 6)]:
		var on_screen := _camera.unproject_position(Vector3(floor_point.x, 0, floor_point.y))

		var found := PointerMove.floor_point(_camera, on_screen)

		assert_vector(found).is_equal_approx(floor_point, Vector2.ONE * 0.01)


func test_a_click_sends_one_move_command() -> void:
	_press(_screen(Vector2(2, 1)))
	_pointer.advance(0.1)
	_release()
	_pointer.advance(1.0)

	assert_int(_orders.sent.size()).is_equal(1)
	assert_vector(_orders.sent[0]).is_equal_approx(Vector2(2, 1), Vector2.ONE * 0.01)


func test_a_short_tap_keeps_its_destination_when_the_camera_moves() -> void:
	_press(_screen(Vector2(2, 1)))
	_camera.position += Vector3(1, 0, 0)
	_pointer.advance(0.1)

	assert_int(_orders.sent.size()).is_equal(1)


func test_a_new_click_changes_the_destination() -> void:
	_press(_screen(Vector2(2, 1)))
	_release()
	_press(_screen(Vector2(-4, 0)))

	assert_vector(_orders.sent[1]).is_equal_approx(Vector2(-4, 0), Vector2.ONE * 0.01)


func test_holding_follows_a_dragged_pointer() -> void:
	_press(_screen(Vector2(2, 1)))
	_move(_screen(Vector2(5, 5)))
	_pointer.advance(0.01)

	assert_vector(_orders.sent[-1]).is_equal_approx(Vector2(5, 5), Vector2.ONE * 0.01)


func test_holding_still_follows_the_floor_that_passes_under_the_pointer() -> void:
	_press(_screen(Vector2(2, 1)))
	_camera.position += Vector3(1, 0, 0)
	_pointer.advance(0.3)

	assert_vector(_orders.sent[-1]).is_equal_approx(Vector2(3, 1), Vector2.ONE * 0.01)


func test_holding_over_the_same_floor_sends_nothing_new() -> void:
	_press(_screen(Vector2(2, 1)))
	_pointer.advance(0.3)
	_pointer.advance(0.3)

	assert_int(_orders.sent.size()).is_equal(1)


func test_moving_without_a_button_sends_nothing() -> void:
	_move(_screen(Vector2(5, 5)))
	_pointer.advance(1.0)

	assert_array(_orders.sent).is_empty()


func test_other_buttons_send_nothing() -> void:
	_press(_screen(Vector2(2, 1)), MOUSE_BUTTON_RIGHT)

	assert_array(_orders.sent).is_empty()


func _screen(floor_point: Vector2) -> Vector2:
	return _camera.unproject_position(Vector3(floor_point.x, 0, floor_point.y))


func _press(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = at
	event.pressed = true
	_pointer.handle(event)


func _release() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	_pointer.handle(event)


func _move(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	_pointer.handle(event)
