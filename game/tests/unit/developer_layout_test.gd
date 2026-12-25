extends GdUnitTestSuite

## The log of the developer panel on screens of different shapes.

const SCENE: PackedScene = preload("res://features/prototype/prototype.tscn")
## In the units of the game: 16:9, 4:3, square and an upright phone.
const SCREENS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(960, 720), Vector2i(720, 720), Vector2i(720, 1558)
]


func test_the_log_shows_all_its_lines_above_the_buttons_on_every_screen() -> void:
	for screen: Vector2i in SCREENS:
		var panel := await _open_panel(screen)
		var label: Label = panel.get_node("Log")
		var shown := label.get_global_rect()

		assert_int(label.get_line_count()).is_equal(1 + 2 * LogReadout.LINES)
		(
			assert_int(label.get_visible_line_count())
			. override_failure_message("lines cut at %s" % screen)
			. is_equal(label.get_line_count())
		)
		for button: Button in panel.get_node("Panel").find_children("*", "Button", true, false):
			(
				assert_bool(shown.intersects(button.get_global_rect()))
				. override_failure_message("%s covers the log at %s" % [button.name, screen])
				. is_false()
			)


## The open panel of a game on a screen of this size, with three events and three errors.
func _open_panel(screen: Vector2i) -> DeveloperPanel:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = screen
	add_child(viewport)
	var scene := SCENE.instantiate()
	viewport.add_child(scene)
	await get_tree().process_frame
	var world: World = scene.get_node("World")
	world.paused = true
	for number in 3:
		world.send(SimCommand.move(10 + number, Vector2.ZERO))
		world.step()
		world.history.add_error("error", "broke %d" % number)
	var panel: DeveloperPanel = world.find_children("*", "CanvasLayer", false, false)[0]
	panel.get_node("Toggle").pressed.emit()
	# The flows of buttons take their places after a few frames.
	for frame in 4:
		await get_tree().process_frame
	return panel
