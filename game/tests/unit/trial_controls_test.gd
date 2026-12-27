extends GdUnitTestSuite

## The buttons of the companion prototype on screens of many shapes, as `controls_layout_test.gd`
## checks those of the game.

const Layout := preload("res://tests/unit/controls_layout_test.gd")
const ABILITIES: PackedStringArray = [
	"Dash/Layer/Button", "Blow/Layer/Button", "Quick/Layer/Button"
]


func test_the_prototype_fits_its_three_abilities_on_every_screen() -> void:
	for points: Vector2 in Layout.SCREENS:
		var rects := _rects_of(await _prototype_on(points))
		_assert_apart(rects, points)
		for path: String in ABILITIES:
			var far := (rects[path] as Rect2).get_center().distance_to(_units(points))
			assert_float(far).override_failure_message(path).is_less_equal(Layout.THUMB_REACH)


func _rects_of(scene: Node) -> Dictionary:
	var rects := {"Box": (scene.find_child("Box", true, false) as Control).get_global_rect()}
	for path: String in ABILITIES:
		var parts := path.split("/")
		var found: Control = scene.find_child(parts[0], true, false).get_node("Layer/Button")
		assert_bool(found.is_visible_in_tree()).override_failure_message(path).is_true()
		rects[path] = found.get_global_rect()
	return rects


func _assert_apart(rects: Dictionary, points: Vector2) -> void:
	var safe := Rect2(Vector2.ZERO, _units(points)).grow(-Layout.EDGE)
	var names := rects.keys()
	for first in names.size():
		var one: String = names[first]
		var message := "%s leaves the screen at %s" % [one, points]
		assert_bool(safe.encloses(rects[one])).override_failure_message(message).is_true()
		for other: String in names.slice(first + 1):
			var touches := (rects[one] as Rect2).grow(Layout.GAP).intersects(rects[other])
			message = "%s touches %s at %s" % [one, other, points]
			assert_bool(touches).override_failure_message(message).is_false()


## The size of the screen as the game sees it: `canvas_items` stretch with `expand`.
func _units(points: Vector2) -> Vector2:
	return (points * Layout.SHORT_SIDE / minf(points.x, points.y)).round()


## A run of the prototype on a screen of this size.
func _prototype_on(points: Vector2) -> Node:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(_units(points))
	add_child(viewport)
	var run: TrialRun = load("res://features/trial/trial_run.tscn").instantiate()
	viewport.add_child(run)
	var fairy: CompanionStats = load("res://features/companion/fairy.tres")
	run.begin(fairy, ElementState.Element.WATER, Trial.SWORD, 1)
	await get_tree().process_frame
	await get_tree().process_frame
	return run
