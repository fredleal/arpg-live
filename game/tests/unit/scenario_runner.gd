class_name ScenarioRunner
extends RefCounted
## Runs scenarios, without a scene, and says what did not happen as expected (docs/scenarios.md).

const KEYS: Array[String] = ["name", "ticks", "expect"]


static func run_folder(folder: String) -> PackedStringArray:
	var files := DirAccess.get_files_at(folder)
	var failures := PackedStringArray()
	for subfolder in DirAccess.get_directories_at(folder):
		failures.append("%s: folders are not read" % subfolder)
	if files.is_empty():
		failures.append("%s: no scenarios" % folder)
	for file in files:
		failures.append_array(_run_file(folder.path_join(file)))
	return failures


static func run(data: Dictionary) -> PackedStringArray:
	var check := DataCheck.new()
	# A copied situation keeps its `situation` part, which a scenario does not read.
	var optional := RunData.OPTIONAL_KEYS + ["situation"]
	check.object(data, "scenario", KEYS + RunData.KEYS, optional)
	var title: Variant = data.get("name", "")
	if not title is String or title.is_empty():
		check.fail("scenario", "'name' must be a text")
		title = "scenario"
	var run_data := RunData.read(data, check)
	var ticks := RunData.read_ticks(data, "scenario", check)
	if run_data.last_command_tick > maxi(ticks, 0):
		check.fail("command", "tick %d is never reached" % run_data.last_command_tick)
	var expectations := _read_expectations(data, ticks, check)
	var failures := check.errors
	if failures.is_empty():
		failures = _play(run_data, ticks, expectations)
	var named := PackedStringArray()
	for failure in failures:
		named.append("%s: %s" % [title, failure])
	return named


static func _run_file(path: String) -> PackedStringArray:
	if path.get_extension() != "json":
		return ["%s: not a .json file" % path.get_file()]
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return ["%s: not a JSON object" % path.get_file()]
	return run(json.data)


static func _read_expectations(
	data: Dictionary, ticks: int, check: DataCheck
) -> Array[ScenarioExpectation]:
	var values := check.list(data, "expect", "scenario")
	if values.is_empty():
		check.fail("scenario", "'expect' is empty")
	var expectations: Array[ScenarioExpectation] = []
	for index in values.size():
		var where := "expectation %d" % (index + 1)
		var expectation := ScenarioExpectation.read(values[index], where, check)
		if expectation.tick < 0 or expectation.tick > ticks:
			check.fail(where, "tick %d is never reached" % expectation.tick)
		expectations.append(expectation)
	return expectations


static func _play(
	run_data: RunData, ticks: int, expectations: Array[ScenarioExpectation]
) -> PackedStringArray:
	var failures := PackedStringArray()
	for tick in ticks + 1:
		if tick > 0:
			run_data.advance()
		for expectation in expectations:
			if expectation.tick != tick:
				continue
			for difference in expectation.differences(run_data.simulation):
				failures.append("tick %d: %s" % [tick, difference])
	return failures
