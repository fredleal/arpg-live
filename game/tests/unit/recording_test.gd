extends GdUnitTestSuite

## The hero walks two legs. The hash is the SHA-256 of the text that docs/recordings.md describes.
const WALK := "res://tests/recordings/hero_walk.json"
const WALK_TEXT := "tick 120\nactor 1 3000 2000 100\n"
const WALK_HASH := "a0ced706ef6c00c02e14d9bed3329913d3266f4c869fa45824c13fc645a4d671"


func test_the_committed_walk_replays_to_the_expected_state() -> void:
	var simulation := _replay(Recording.load_file(WALK))

	assert_str(StateHash.text(simulation)).is_equal(WALK_TEXT)
	assert_str(StateHash.of(simulation)).is_equal(WALK_HASH)


func test_save_and_load_give_the_same_data() -> void:
	var data := Recording.load_file(WALK)
	data["actors"][0]["speed"] = 1.0 / 3.0
	data["commands"][0]["move"] = [0.1, -1.0 / 7.0]
	var path := create_temp_dir("recording").path_join("saved.json")

	assert_int(Recording.save_file(path, data)).is_equal(OK)

	var loaded := Recording.load_file(path)
	# Exact comparison of everything: a number that loses precision on the way must fail.
	assert_bool(loaded == data).override_failure_message("%s\n%s" % [loaded, data]).is_true()


func test_two_replays_give_the_same_hash() -> void:
	var data := Recording.load_file(WALK)

	assert_str(StateHash.of(_replay(data))).is_equal(StateHash.of(_replay(data)))


func test_a_changed_command_gives_another_hash() -> void:
	var data := Recording.load_file(WALK)
	var before := StateHash.of(_replay(data))
	data["commands"][1]["move"] = [3, 2.5]

	assert_str(StateHash.of(_replay(data))).is_not_equal(before)


func test_a_broken_recording_says_what_is_wrong() -> void:
	var check := DataCheck.new()

	Recording.read({"seed": 1, "bounds": [0, 0, 1, 1], "actors": [], "commands": []}, check)

	assert_array(check.errors).contains(["recording: missing 'ticks'"])


func test_a_command_after_the_end_is_refused() -> void:
	var data := Recording.load_file(WALK)
	data["ticks"] = 10
	var check := DataCheck.new()

	Recording.read(data, check)

	assert_array(check.errors).contains(["recording: a command comes after the last tick"])


func test_a_copied_fight_keeps_its_exit() -> void:
	var simulation := Simulation.new(0, Rect2(-8, -8, 16, 16))
	simulation.exit_point = Vector2(3, -2)
	simulation.exit_radius = 1.5
	var recording := Recording.of_start(simulation)
	recording["ticks"] = 0

	var text := Situation.write(recording, simulation, {})
	var check := DataCheck.new()
	var opened := Recording.replay(Situation.read(text, check)["recording"], check)

	assert_array(check.errors).is_empty()
	assert_vector(opened.exit_point).is_equal(Vector2(3, -2))
	assert_float(opened.exit_radius).is_equal(1.5)
	assert_str(StateHash.of(opened)).is_equal(StateHash.of(simulation))


func _replay(data: Dictionary) -> Simulation:
	var check := DataCheck.new()
	var simulation := Recording.replay(data, check)
	assert_array(check.errors).is_empty()
	return simulation


func test_a_refused_run_does_not_look_for_free_places_for_its_bodies() -> void:
	var data := Recording.load_file(WALK)
	var actor: Dictionary = data["actors"][0]
	actor["body_radius"] = 0.4
	data["actors"] = [actor, actor.duplicate()]
	# Refused for this, while its bounds are still good.
	data["developer"] = "yes"
	var check := DataCheck.new()

	var run := Recording.read(data, check)

	assert_array(check.errors).is_not_empty()
	var actors := run.simulation.actors()
	assert_vector(actors[1].position).is_equal(actors[0].position)
