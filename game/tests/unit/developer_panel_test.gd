extends GdUnitTestSuite

const SCENE := "res://features/prototype/prototype.tscn"


func after_test() -> void:
	DeveloperTools.enabled = true


func test_a_scene_with_a_world_gets_a_closed_panel() -> void:
	var panel := await _open_scene()

	assert_bool(panel.get_node("Toggle").visible).is_true()
	assert_bool(panel.get_node("Panel").visible).is_false()


func test_a_build_without_the_panel_has_none() -> void:
	DeveloperTools.enabled = false

	assert_object(await _open_scene()).is_null()


func test_a_click_on_the_button_opens_and_closes_the_panel() -> void:
	var panel := await _open_scene()
	var toggle: Button = panel.get_node("Toggle")

	await _click(toggle)
	assert_bool(panel.get_node("Panel").visible).is_true()

	await _click(toggle)
	assert_bool(panel.get_node("Panel").visible).is_false()


func test_the_buttons_control_time() -> void:
	var panel := await _open_scene()
	var world: World = panel.world
	await _click(panel.get_node("Toggle"))

	await _click(panel.button("Pause"))
	var tick := world.simulation.tick_count
	await _click(panel.button("Step"))
	await _click(panel.button("Fast"))

	assert_bool(world.paused).is_true()
	assert_int(world.simulation.tick_count).is_equal(tick + 1)
	assert_float(world.speed).is_equal(4.0)


func test_a_click_on_the_panel_does_not_reach_the_game() -> void:
	var panel := await _open_scene()
	var hero: SimActor = panel.world.simulation.actor(1)
	await _click(panel.get_node("Toggle"))

	await _click(panel.get_node("Panel/Rows/State"))
	panel.world.step()

	assert_int(hero.order).is_equal(SimActor.Order.NONE)


func test_shows_the_tick_the_seed_and_each_actor() -> void:
	var panel := await _open_scene()
	panel.world.paused = true
	await _click(panel.get_node("Toggle"))

	var text: String = panel.get_node("Panel/Rows/State").text

	var tick: int = panel.world.simulation.tick_count
	assert_str(text).starts_with("Tick %d, seed 0" % tick)
	assert_str(text).contains("#1: 100/100 none").contains("#2: 30/30 attack")


func test_shows_the_last_events_and_errors_and_how_many_errors() -> void:
	var panel := await _open_scene()
	var world: World = panel.world
	world.paused = true
	for number in 5:
		world.send(SimCommand.move(10 + number, Vector2.ZERO))
		world.step()
		world.history.add_error("error", "broke %d" % number)

	await _click(panel.get_node("Toggle"))

	var text: String = panel.get_node("Log").text
	assert_str(text).contains("Errors: 5")
	assert_str(text).contains("actor 14").contains("actor 12").not_contains("actor 11")
	assert_str(text).contains("broke 4").contains("broke 2").not_contains("broke 1")


func test_the_switch_draws_reach_and_detection_on_the_floor() -> void:
	var panel := await _open_scene()
	var rings: RangeRings = panel.get_node("Rings")
	await _click(panel.get_node("Toggle"))
	assert_bool(rings.visible).is_false()

	await _click(panel.button("Ranges"))
	await get_tree().process_frame

	# The hero's reach, and the enemy's reach and detection.
	assert_bool(rings.visible).is_true()
	assert_int(rings.get_child_count()).is_equal(3)


func test_the_ranges_show_both_attacks_of_a_boss() -> void:
	var world: World = auto_free(World.new())
	var rings: RangeRings = auto_free(RangeRings.new())
	add_child(world)
	add_child(rings)
	rings.world = world
	world.start(Rect2(-10, -10, 20, 20))
	var stats: ActorStats = Fight.HERO_STATS.duplicate(true)
	stats.volley = stats.attack.duplicate()
	stats.volley.reach = 8.0
	world.simulation.add_actor(stats, Vector2.ZERO)

	rings.refresh()

	assert_int(rings.get_child_count()).is_equal(2)


func test_the_panel_test_scene_runs_in_a_build_without_the_panel() -> void:
	DeveloperTools.enabled = false

	var scene := scene_runner("res://tests/scenes/developer_panel.tscn").scene()
	await get_tree().process_frame

	assert_bool(scene.get_node("World").paused).is_false()


## The panel of the scene, or null when it got none.
func _open_scene() -> DeveloperPanel:
	var scene := scene_runner(SCENE).scene()
	await get_tree().process_frame
	await get_tree().process_frame
	var found := scene.get_node("World").find_children("*", "CanvasLayer", false, false)
	return null if found.is_empty() else found[0]


func _click(control: Control) -> void:
	PointerInput.click(control.get_viewport(), control.get_global_rect().get_center())
	await get_tree().process_frame
