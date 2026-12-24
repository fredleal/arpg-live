extends GdUnitTestSuite

## An actor that walks 0.1 m per tick to the point (1, 0).
const GOOD := """{
	"name": "walks", "seed": 1, "bounds": [-10, -10, 20, 20], "ticks": 10,
	"actors": [{"position": [0, 0], "speed": 6, "max_health": 10, "detection": 0,
		"attack": {"damage": 1, "reach": 1, "cooldown_ticks": 30}}],
	"commands": [{"tick": 1, "actor": 1, "move": [1, 0]}],
	"expect": [{"tick": 10, "actor": 1, "position": [1, 0], "health": 10, "order": "none"}]
}"""


func test_a_scenario_that_holds_has_no_failures() -> void:
	assert_array(ScenarioRunner.run(_good())).is_empty()


func test_a_failure_names_the_scenario_the_tick_and_both_values() -> void:
	var data := _good()
	data["expect"][0]["health"] = 7

	assert_array(ScenarioRunner.run(data)).contains_exactly(
		["walks: tick 10: actor 1 health: expected 7, got 10"]
	)


func test_positions_have_a_tolerance_of_a_millimeter() -> void:
	var data := _good()
	data["expect"][0]["position"] = [1.0009, 0]
	assert_array(ScenarioRunner.run(data)).is_empty()

	data["expect"][0]["position"] = [1.0011, 0]
	assert_array(ScenarioRunner.run(data)).has_size(1)


func test_the_events_of_a_tick_must_match_exactly() -> void:
	var data := _good()
	data["expect"] = [{"tick": 1, "events": [{"kind": "death", "actor": 1}]}]

	_assert_fails(data, "tick 1: events: expected")


func test_an_expectation_about_an_unknown_actor_fails() -> void:
	var data := _good()
	data["expect"][0]["actor"] = 2

	_assert_fails(data, "no actor 2")


func test_unknown_keys_fail_at_every_level() -> void:
	for path: Array in [[], ["actors", 0], ["actors", 0, "attack"], ["commands", 0], ["expect", 0]]:
		var data := _good()
		_at(data, path)["colour"] = 1

		_assert_fails(data, "unknown key 'colour'")


func test_missing_parts_fail() -> void:
	for path: Array in [["seed"], ["expect"], ["actors", 0, "speed"], ["commands", 0, "tick"]]:
		var data := _good()
		var key: String = path.pop_back()
		_at(data, path).erase(key)

		_assert_fails(data, "missing '%s'" % key)


func test_values_of_the_wrong_kind_fail() -> void:
	for wrong: Array in [["seed", "one"], ["bounds", [1, 2]], ["actors", {}], ["ticks", 1.5]]:
		var data := _good()
		data[wrong[0]] = wrong[1]

		_assert_fails(data, wrong[0])


func test_a_scenario_that_expects_nothing_fails() -> void:
	var data := _good()
	data["expect"] = []
	_assert_fails(data, "expect")

	data["expect"] = [{"tick": 1, "actor": 1}]
	_assert_fails(data, "checks nothing")


func test_a_command_needs_exactly_one_order() -> void:
	var data := _good()
	data["commands"][0]["attack"] = 1
	_assert_fails(data, "exactly one of")

	data["commands"][0] = {"tick": 1, "actor": 1}
	_assert_fails(data, "exactly one of")


func test_a_tick_that_is_never_reached_fails() -> void:
	for list: String in ["commands", "expect"]:
		var data := _good()
		data[list][0]["tick"] = 11

		_assert_fails(data, "never reached")


func test_an_empty_folder_fails() -> void:
	var folder := create_temp_dir("empty")

	assert_array(ScenarioRunner.run_folder(folder)).contains_exactly(["%s: no scenarios" % folder])


func test_a_file_that_is_not_a_scenario_fails() -> void:
	var folder := create_temp_dir("broken")
	FileAccess.open(folder + "/broken.json", FileAccess.WRITE).store_string("{")
	FileAccess.open(folder + "/notes.txt", FileAccess.WRITE).store_string(GOOD)

	assert_array(ScenarioRunner.run_folder(folder)).contains_exactly_in_any_order(
		["broken.json: not a JSON object", "notes.txt: not a .json file"]
	)


func _good() -> Dictionary:
	return JSON.parse_string(GOOD)


func _at(data: Variant, path: Array) -> Variant:
	for key: Variant in path:
		data = data[key]
	return data


func _assert_fails(data: Dictionary, message: String) -> void:
	assert_str("\n".join(ScenarioRunner.run(data))).contains(message)
