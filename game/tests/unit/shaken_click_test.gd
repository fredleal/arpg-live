extends GdUnitTestSuite
## A click on a shaking picture lands where it would on a still one.

const CAMERA: PackedScene = preload("res://features/room/iso_camera.tscn")
const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const SHAKEN := Vector2(1, -1)

var _world: World
var _camera: IsoCamera
var _pointer: PointerMove


func before_test() -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(1280, 720)
	add_child(viewport)
	_camera = CAMERA.instantiate()
	viewport.add_child(_camera)
	_world = auto_free(World.new())
	_world.start(Rect2(-8, -8, 16, 16))
	var orders: HeroOrders = auto_free(HeroOrders.new())
	orders.world = _world
	orders.actor_id = _world.simulation.add_actor(HERO_STATS, Vector2.ZERO)
	_pointer = auto_free(PointerMove.new())
	_pointer.camera = _camera
	_pointer.orders = orders


func test_the_destination_is_the_same_also_while_holding() -> void:
	var on_screen := _camera.unproject_position(Vector3(2, 0, 1))
	await _shake()

	_pointer.handle(PointerInput.button(on_screen, true))
	_pointer.advance(0.3)
	_world.step()

	var hero := _world.simulation.actor(1)
	assert_vector(hero.order_point).is_equal_approx(Vector2(2, 1), Vector2.ONE * 0.001)


func test_the_same_target_is_attacked() -> void:
	_world.simulation.add_actor(HERO_STATS, Vector2(3, -2))
	var other := _world.simulation.add_actor(HERO_STATS, Vector2(4, -2))
	var on_screen := _camera.unproject_position(Vector3(4, 0, -2))
	await _shake()

	_pointer.handle(PointerInput.button(on_screen, true))
	_world.step()

	assert_int(_world.simulation.actor(1).order_target).is_equal(other)


func _shake() -> void:
	_camera.picture_offset = SHAKEN
	await get_tree().process_frame
	# Without a screen nothing is drawn.
	RenderingServer.frame_pre_draw.emit()
	# The picture did move.
	var moved := _camera.picture_transform().origin.distance_to(_camera.global_position)
	assert_float(moved).is_equal_approx(SHAKEN.length(), 0.001)
