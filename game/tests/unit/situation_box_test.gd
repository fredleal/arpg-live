extends GdUnitTestSuite

const SCENE := "res://features/prototype/prototype.tscn"


func test_copy_shows_the_selected_text_and_open_brings_the_moment_back() -> void:
	var box := await _open_box()
	box.world.paused = true
	var copied_tick := box.world.simulation.tick_count
	var copied := StateHash.of(box.world.simulation)

	box.copy()
	var text := box.field.content()
	assert_str(box.field.get_selected_text()).is_equal(text)
	assert_str(text).contains('"scene": "prototype"')
	for tick in 30:
		box.world.step()
	box.ask()
	box.field.text = text
	box.get_node("Bottom/Buttons/Load").pressed.emit()

	assert_bool(box.visible).is_false()
	assert_int(box.world.simulation.tick_count).is_equal(copied_tick)
	assert_str(StateHash.of(box.world.simulation)).is_equal(copied)


func test_a_broken_text_says_why_and_changes_nothing() -> void:
	var box := await _open_box()
	box.world.paused = true
	var before := box.world.simulation

	box.ask()
	box.field.text = "{"
	box.get_node("Bottom/Buttons/Load").pressed.emit()

	assert_bool(box.visible).is_true()
	assert_str(box.message.text).contains("Nothing changed").contains("not a JSON object")
	assert_object(box.world.simulation).is_same(before)


func test_another_hash_says_that_the_rules_changed() -> void:
	var box := await _open_box()
	box.world.paused = true
	box.copy()
	var data := JSON.parse_string(box.field.content()) as Dictionary
	data["situation"]["hash"] = "0000"

	box.field.text = JSON.stringify(data)
	box.get_node("Bottom/Buttons/Load").pressed.emit()

	assert_bool(box.visible).is_true()
	assert_str(box.message.text).contains("rules changed")


func test_a_run_too_long_to_open_is_not_copied() -> void:
	var box := await _open_box()
	box.world.paused = true
	box.world.simulation.tick_count = RunData.MAX_TICKS + 1

	box.copy()

	assert_str(box.field.content()).is_empty()
	assert_str(box.message.text).contains("too long to open again")


func test_a_run_with_too_many_actors_to_open_is_not_copied() -> void:
	var box := await _open_box()
	box.world.paused = true
	var simulation := box.world.simulation
	# Without bodies: finding room for a thousand of them would take minutes.
	var stats: ActorStats = simulation.actor(1).stats.duplicate()
	stats.body_radius = 0.0
	for each in RunData.MAX_ACTORS:
		simulation.add_actor(stats, Vector2.ZERO)

	box.copy()

	assert_str(box.field.content()).is_empty()
	assert_str(box.message.text).contains("too many actors to open again")


func test_the_test_scene_shows_the_copied_moment_paused() -> void:
	var scene := scene_runner("res://tests/scenes/situation.tscn").scene()
	for frame in 3:
		await get_tree().process_frame
	var world: World = scene.get_node("World")

	assert_bool(world.paused).is_true()
	assert_int(world.simulation.tick_count).is_equal(235)


func _open_box() -> SituationBox:
	var scene := scene_runner(SCENE).scene()
	for frame in 3:
		await get_tree().process_frame
	var panel := scene.get_node("World").find_children("*", "CanvasLayer", false, false)[0]
	return panel.get_node("SituationBox")
