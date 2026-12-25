extends GdUnitTestSuite

## The replay test scene draws every actor of a recording and stops where it ends.

const SCENE := "res://tests/scenes/replay.tscn"
const FOLDER := "res://tests/recordings/"


func test_it_draws_one_body_for_each_actor() -> void:
	var replay := _open("hero_walk")

	assert_int(replay.bodies().size()).is_equal(1)


func test_it_shows_the_last_state_of_the_recording() -> void:
	var replay := _open("prototype_win")

	replay.advance(replay.ticks_left())

	assert_int(replay.ticks_left()).is_equal(0)
	assert_str(replay.state_hash()).is_equal(_expected("prototype_win"))
	assert_bool(replay.bodies()[2].visible).is_false()


func test_it_runs_on_until_the_dead_have_fallen() -> void:
	var replay := _open("prototype_win")
	var world: World = replay.get_node("World")

	replay.advance(replay.ticks_left())

	assert_int(world.clock()).is_equal(world.simulation.tick_count + Replay.TAIL_TICKS)


func test_who_is_left_stands_at_rest_at_the_end() -> void:
	var replay := _open("prototype_win")

	replay.advance(replay.ticks_left())

	var pose: BodyPose = replay.bodies()[1].get_node("Pose")
	assert_that(pose.transform).is_equal(Transform3D.IDENTITY)


func test_a_copied_situation_replays_too() -> void:
	var replay := _open("copied_situation")

	replay.advance(replay.ticks_left())

	assert_str(replay.state_hash()).is_equal(_expected("copied_situation"))


func test_a_broken_text_says_what_is_wrong() -> void:
	var replay := _open("hero_walk")

	assert_array(replay.open("{}")).is_not_empty()


func test_a_tap_on_the_end_message_starts_the_recording_again() -> void:
	var replay := _open("prototype_win")
	var total := replay.ticks_left()
	replay.advance(total)

	replay.get_node("Hud").restart_requested.emit()

	assert_int(replay.ticks_left()).is_equal(total)
	assert_bool(replay.bodies()[2].visible).is_true()


func test_a_dungeon_is_drawn_with_its_floor_and_a_camera_on_the_hero() -> void:
	var replay := _open("dungeon_win")
	var floor_view: FloorView = replay.get_node("FloorView")

	assert_int(floor_view.floor_count()).is_greater(0)
	assert_bool((replay.get_node("Room/Floor") as Node3D).visible).is_false()
	assert_object((replay.get_node("IsoCamera") as IsoCamera).target).is_same(replay.bodies()[1])
	replay.open(FileAccess.get_file_as_string(FOLDER + "prototype_win.json"))
	assert_bool((replay.get_node("Room/Floor") as Node3D).visible).is_true()
	assert_int(floor_view.floor_count()).is_equal(0)


func test_the_committed_dungeon_is_won() -> void:
	var replay := _open("dungeon_win")

	replay.advance(replay.ticks_left())

	var world: World = replay.get_node("World")
	assert_int(Outcome.of(world.simulation, 1)).is_equal(Outcome.Result.WON)


func _open(recording: String) -> Replay:
	var replay: Replay = auto_free(load(SCENE).instantiate())
	add_child(replay)
	var errors := replay.open(FileAccess.get_file_as_string(FOLDER + recording + ".json"))
	assert_array(errors).is_empty()
	return replay


func _expected(recording: String) -> String:
	return FileAccess.get_file_as_string(FOLDER + recording + ".hash").strip_edges()
