extends GdUnitTestSuite

## Every recording in `tests/recordings/` still ends in the state that the `.hash` file next to it
## expects. How to accept a new hash on purpose: docs/recordings.md.

const FOLDER := "res://tests/recordings/"


func test_every_recording_ends_with_its_expected_hash() -> void:
	var problems := PackedStringArray()
	var files := _recordings()
	for file in files:
		var problem := _problem_of(file)
		if not problem.is_empty():
			problems.append(problem)

	assert_array(files).is_not_empty()
	assert_bool(problems.is_empty()).override_failure_message("\n".join(problems)).is_true()


func test_the_prototype_fight_is_whole_and_won() -> void:
	var data := Recording.load_file(FOLDER + "prototype_win.json")
	var check := DataCheck.new()
	var simulation := Recording.replay(data, check)

	assert_array(check.errors).is_empty()
	assert_int(int(data["commands"][0]["tick"])).is_equal(1)
	assert_int(Outcome.of(simulation, 1)).is_equal(Outcome.Result.WON)


func _recordings() -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension() == "json":
			found.append(file)
	return found


## Empty when the recording replays to its expected hash.
func _problem_of(file: String) -> String:
	var check := DataCheck.new()
	var text := FileAccess.get_file_as_string(FOLDER + file)
	var simulation := Recording.replay(Replay.recording_in(text, check), check)
	if not check.errors.is_empty():
		return "%s: %s" % [file, ", ".join(check.errors)]
	var hash_file := FOLDER + file.get_basename() + ".hash"
	var expected := FileAccess.get_file_as_string(hash_file).strip_edges()
	var actual := StateHash.of(simulation)
	if actual == expected:
		return ""
	return "%s: expected hash %s, got %s" % [file, expected if expected else "(none)", actual]
