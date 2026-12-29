extends GdUnitTestSuite
## The charged attack on the floor: a filled lane while it is held, only an outline when it struck.

const WARRIOR: HeroClass = preload("res://features/classes/warrior.tres")

var _world: World
var _view: HeavyView


func before_test() -> void:
	_world = auto_free(World.new())
	add_child(_world)
	_world.set_physics_process(false)
	_world.start(Rect2(0, 0, 20, 20))
	_world.simulation.add_actor(WARRIOR.armed_stats(), Vector2(10, 10))
	_view = auto_free(HeavyView.new())
	_view.world = _world
	add_child(_view)
	_view.set_process(false)


func test_a_strike_is_a_thin_outline_that_fades() -> void:
	_strike()

	_view.refresh()
	var first := _alpha_of(_shown()[0])
	_world.step()
	_view.refresh()

	assert_int(_shown().size()).is_equal(1)
	assert_object(_shown()[0].mesh).is_instanceof(ArrayMesh)
	assert_float(_alpha_of(_shown()[0])).is_less(first)


func test_the_outline_goes_away() -> void:
	_strike()
	for tick in HeavyView.SHOWN_TICKS:
		_view.refresh()
		_world.step()

	_view.refresh()

	assert_array(_shown()).is_empty()


func _strike() -> void:
	var event := SimEvent.new(SimEvent.Kind.HEAVY, HeavyView.HERO_ID)
	event.at = Vector2.RIGHT
	_view.show_events([event])


func _shown() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for child: Node in _view.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).visible:
			found.append(child)
	return found


func _alpha_of(part: MeshInstance3D) -> float:
	return (part.material_override as StandardMaterial3D).albedo_color.a
