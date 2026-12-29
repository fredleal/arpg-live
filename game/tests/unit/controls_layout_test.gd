extends GdUnitTestSuite

## The controls of the touch layout together, on screens of many shapes. A new one goes into
## `CONTROLS`.

## The game itself: the test scenes of the dungeon have no pause button.
const GAME: PackedScene = preload("res://features/dungeon/dungeon_game.tscn")
const SAVE := "user://controls_layout_test.json"
## In points: two phones, a tablet and a phone on their side and upright, and two monitors.
const SCREENS: Array[Vector2] = [
	Vector2(360, 640),
	Vector2(390, 844),
	Vector2(844, 390),
	Vector2(768, 1024),
	Vector2(1024, 768),
	Vector2(1920, 1080),
	Vector2(2560, 1080),
]
## The map, the health and the floor take no touch, but nothing may lie on them.
const CONTROLS: PackedStringArray = [
	"Menu/Pause",
	"PotionButton/Drink",
	"Dash/Layer/Button",
	"Attack/Button",
	"Skills/Skill1",
	"Skills/Skill2",
	"Skills/Skill3",
	"Skills/Skill4",
	"Box",
	"ScreenLayout/Health",
	"Hud/Floor",
]
const MOST_USED: PackedStringArray = ["Attack/Button"]
const SKILLS: PackedStringArray = [
	"Skills/Skill1", "Skills/Skill2", "Skills/Skill3", "Skills/Skill4"
]
const SMALLEST_PHONE := 360.0
const SMALLEST_TARGET := 44.0
## In units of the game, which has 720 of them on the short side of the screen.
const SHORT_SIDE := 720.0
const EDGE := 16.0
const THUMB_REACH := 320.0
## The four skills lie around the attack button, so a little further.
const SKILL_REACH := 360.0
## The least room between two controls, so that they never look glued.
const GAP := 8.0

## Whether the games of the test have the larger text: the game takes it from its save file.
var _large := false


func before_test() -> void:
	_large = false


func test_no_control_overlaps_another_or_leaves_the_screen() -> void:
	for points: Vector2 in SCREENS:
		var rects := _rects_of(await _game_on(points))
		var safe := Rect2(Vector2.ZERO, _units(points)).grow(-EDGE)
		var names := rects.keys()
		for first in names.size():
			var one: String = names[first]
			(
				assert_bool(safe.encloses(rects[one]))
				. override_failure_message("%s leaves the screen at %s" % [one, points])
				. is_true()
			)
			for other: String in names.slice(first + 1):
				(
					assert_bool((rects[one] as Rect2).grow(GAP).intersects(rects[other]))
					. override_failure_message(
						"%s overlaps or touches %s at %s" % [one, other, points]
					)
					. is_false()
				)


func test_nothing_overlaps_with_larger_text() -> void:
	for language: String in ["en", "pt"]:
		TranslationServer.set_locale(language)
		_large = true
		var scene := await _game_on(SCREENS[0])
		var pause: Button = scene.get_node("Menu/Pause")
		assert_int(pause.get_theme_font_size("font_size")).is_greater(pause.get_meta(TextSize.META))
		await test_no_control_overlaps_another_or_leaves_the_screen()
	TextSize.apply(get_tree(), false)
	TranslationServer.set_locale("en")


func test_touch_targets_are_large_enough_on_the_smallest_phone() -> void:
	var smallest := SMALLEST_TARGET * SHORT_SIDE / SMALLEST_PHONE
	var rects := _rects_of(await _game_on(SCREENS[0]))
	for read_only: String in ["Box", "ScreenLayout/Health", "Hud/Floor"]:
		rects.erase(read_only)
	for each: String in rects:
		var size: Vector2 = (rects[each] as Rect2).size
		(
			assert_float(minf(size.x, size.y))
			. override_failure_message("%s is too small: %s" % [each, size])
			. is_greater_equal(smallest)
		)


func test_the_most_used_buttons_are_within_reach_of_the_right_thumb() -> void:
	for points: Vector2 in SCREENS:
		var rects := _rects_of(await _game_on(points))
		for each: String in MOST_USED:
			var far := (rects[each] as Rect2).get_center().distance_to(_units(points))
			(
				assert_float(far)
				. override_failure_message("%s is out of reach at %s" % [each, points])
				. is_less_equal(THUMB_REACH)
			)
		for each: String in SKILLS:
			var far := (rects[each] as Rect2).get_center().distance_to(_units(points))
			assert_float(far).override_failure_message(each).is_less_equal(SKILL_REACH)


## Nothing but the floor lies over the middle of the screen, where the hero is, wide or upright.
func test_no_button_covers_the_hero() -> void:
	for points: Vector2 in SCREENS:
		var rects := _rects_of(await _game_on(points))
		var middle := _units(points) / 2.0
		var hero := Rect2(middle - Vector2(50, 100), Vector2(100, 150))
		for each: String in rects:
			var covers := (rects[each] as Rect2).intersects(hero)
			assert_bool(covers).override_failure_message("%s at %s" % [each, points]).is_false()


func test_the_exit_sign_stays_off_the_controls_wherever_the_exit_is() -> void:
	for points: Vector2 in SCREENS:
		var scene := await _game_on(points)
		var camera: IsoCamera = scene.find_child("IsoCamera")
		var exit: ExitMarker = scene.find_child("ExitMarker")
		var sign_label: Label = exit.get_node("Layer/Sign")
		var rects := _rects_of(scene)
		for point: Vector2 in _around(_units(points)):
			exit.show_at(FloorPoint.under(camera, point))
			await get_tree().process_frame
			for each: String in rects:
				(
					assert_bool(sign_label.get_global_rect().intersects(rects[each]))
					. override_failure_message("sign on %s at %s, %s" % [each, points, point])
					. is_false()
				)


## Points of the screen far out of view, in every direction.
func _around(screen: Vector2) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for x in range(-200, int(screen.x) + 200, 40):
		points.append_array([Vector2(x, -3000), Vector2(x, screen.y + 3000)])
	for y in range(-200, int(screen.y) + 200, 40):
		points.append_array([Vector2(-3000, y), Vector2(screen.x + 3000, y)])
	return points


## The size of the screen as the game sees it: `canvas_items` stretch with `expand`.
func _units(points: Vector2) -> Vector2:
	return (points * SHORT_SIDE / minf(points.x, points.y)).round()


## A dungeon on a screen of this size.
func _game_on(points: Vector2) -> Node:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(_units(points))
	add_child(viewport)
	var options := GameOptions.new()
	options.large_text = _large
	options.language = TranslationServer.get_locale() if _large else ""
	options.screen = "touch"
	options.keep(SAVE)
	var scene := GAME.instantiate()
	scene.shows_title = false
	scene.save_path = SAVE
	viewport.add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	return scene


## Where each of `CONTROLS` is, by its path.
func _rects_of(scene: Node) -> Dictionary:
	var rects := {}
	for path: String in CONTROLS:
		var parts := path.split("/")
		# The loot view has a "Hud" of its own, so the game's comes first.
		var found: Node = scene.get_node_or_null(NodePath(parts[0]))
		if found == null:
			found = scene.find_child(parts[0], true, false)
		if parts.size() > 1:
			found = found.get_node("/".join(parts.slice(1)))
		(
			assert_bool((found as Control).is_visible_in_tree())
			. override_failure_message(path)
			. is_true()
		)
		var control := found as Control
		rects[path] = control.get_global_transform() * Rect2(Vector2.ZERO, control.size)
	return rects
