extends GdUnitTestSuite

## Broken data never breaks the game: the good files of the repository, changed at random, either
## open or are refused with a message, quickly and without an error. A failure names its seed.

const FOLDERS: Array[String] = ["res://tests/recordings/", "res://tests/scenarios/"]
const CASES := 5000
## A freeze takes much longer. A machine of CI is about three times slower than a computer at home.
const MAX_USEC := 3_000_000
const MAX_PROBLEMS := 10


func test_broken_texts_open_or_are_refused_and_what_opens_runs() -> void:
	var good := _good_texts()
	var history := RunLog.new()
	var capture := ErrorCapture.new(history)
	var problems := PackedStringArray()
	var opened := 0
	OS.add_logger(capture)
	for seed_value in range(1, CASES + 1):
		var text := DataMutator.new(seed_value).broken(good[seed_value % good.size()])
		var start := Time.get_ticks_usec()
		var result := _try(text)
		var usec := Time.get_ticks_usec() - start
		opened += int(result.is_empty())
		var problem := _problem(result, usec, history)
		if problem and problems.size() < MAX_PROBLEMS:
			problems.append("seed %d: %s" % [seed_value, problem])
		history.clear()
	OS.remove_logger(capture)

	print("broken data: %d texts read, %d opened" % [CASES, opened])
	assert_str("\n".join(problems)).is_empty()
	assert_int(opened).is_between(CASES / 20, CASES - CASES / 20)


## Reads a text as "Open situation" and as the replay do, and runs what opens for 60 ticks.
## Returns the messages that refused it.
func _try(text: String) -> PackedStringArray:
	var pasted := DataCheck.new()
	Situation.read(text, pasted)
	var check := DataCheck.new()
	var data := Replay.recording_in(text, check)
	if not check.errors.is_empty():
		return check.errors
	var run := Recording.read(data, check)
	if check.errors.is_empty():
		for tick in 60:
			run.advance()
	return check.errors


func _problem(refused: PackedStringArray, usec: int, history: RunLog) -> String:
	if history.error_count() > 0:
		return "printed " + " | ".join(history.errors().slice(0, 2))
	if usec > MAX_USEC:
		return "took %d ms" % (usec / 1000)
	if not refused.is_empty() and refused[0].strip_edges().is_empty():
		return "refused without a message"
	return ""


## The files as recordings: a scenario loses its name and what it expects.
func _good_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for folder in FOLDERS:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() == "json":
				texts.append(_as_recording(FileAccess.get_file_as_string(folder + file)))
	return texts


func _as_recording(text: String) -> String:
	var data: Dictionary = JSON.parse_string(text)
	if not data.has("situation"):
		data.erase("name")
		data.erase("expect")
	return JSON.stringify(data, "", false, true)
