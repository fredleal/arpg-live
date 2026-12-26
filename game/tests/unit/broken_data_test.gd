extends GdUnitTestSuite

## Broken data never breaks the game: the good files of the repository, changed at random, either
## open or are refused with a message, quickly and without an error. A failure names its seed.

const FOLDERS: Array[String] = ["res://tests/recordings/", "res://tests/scenarios/"]
const CASES_PER_FILE := 36
## In yardsticks. A freeze guard with wide room: the slowest cases take about 3, and a freeze
## takes much longer.
const MAX_CASE := 40.0
## The average case takes about 0.016, so this leaves five times as much and still fails loading
## that got ten times slower.
const MAX_AVERAGE := 0.08
const MAX_PROBLEMS := 10

var _problems := PackedStringArray()
var _opened := 0
var _total_usec := 0
var _yardstick := 0


func test_broken_texts_open_or_are_refused_and_what_opens_runs() -> void:
	var good := _good_texts()
	var cases := BrokenDataCases.of(PackedStringArray(good.keys()), CASES_PER_FILE)
	var history := RunLog.new()
	var capture := ErrorCapture.new(history)
	var first_yardstick := Yardstick.usec()
	_yardstick = first_yardstick
	OS.add_logger(capture)
	for case: Array in cases:
		_run_case(case, good[case[0]], history)
		history.clear()
	OS.remove_logger(capture)

	print("broken data: %d texts read, %d opened" % [cases.size(), _opened])
	assert_str("\n".join(_problems)).is_empty()
	assert_int(_opened).is_between(cases.size() / 20, cases.size() - cases.size() / 20)
	var average := Yardstick.count(float(_total_usec) / cases.size(), first_yardstick)
	assert_float(average).is_less(MAX_AVERAGE)


func _run_case(case: Array, good: String, history: RunLog) -> void:
	var text := DataMutator.new(case[1]).broken(good)
	var start := Time.get_ticks_usec()
	var result := _try(text)
	var usec := Time.get_ticks_usec() - start
	_total_usec += usec
	_opened += int(result.is_empty())
	var problem := _slow(usec)
	if not problem:
		problem = _problem(result, history)
	if problem and _problems.size() < MAX_PROBLEMS:
		_problems.append("%s seed %d: %s" % [case[0], case[1], problem])


## Only a case that looks slow is worth another yardstick: the computer may be busy now.
func _slow(usec: int) -> String:
	if usec <= MAX_CASE * _yardstick:
		return ""
	_yardstick = Yardstick.usec()
	return "" if usec <= MAX_CASE * _yardstick else "took %d ms" % (usec / 1000)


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


func _problem(refused: PackedStringArray, history: RunLog) -> String:
	if history.error_count() > 0:
		return "printed " + " | ".join(history.errors().slice(0, 2))
	if not refused.is_empty() and refused[0].strip_edges().is_empty():
		return "refused without a message"
	return ""


## The files as recordings, by path: a scenario loses its name and what it expects.
func _good_texts() -> Dictionary:
	var texts := {}
	for folder in FOLDERS:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() == "json":
				texts[folder + file] = _as_recording(FileAccess.get_file_as_string(folder + file))
	return texts


func _as_recording(text: String) -> String:
	var data: Dictionary = JSON.parse_string(text)
	if not data.has("situation"):
		data.erase("name")
		data.erase("expect")
	return JSON.stringify(data, "", false, true)
