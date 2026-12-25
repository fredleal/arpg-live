extends GdUnitTestSuite
## Data with impossible numbers is refused, with a message that says which one.


func test_negative_numbers_of_an_actor_are_refused() -> void:
	var data := _recording()
	var actor: Dictionary = data["actors"][0]
	actor["speed"] = -1
	actor["detection"] = -0.5
	actor["attack"] = {"damage": -2, "reach": -1, "cooldown_ticks": -3}

	(
		assert_array(_errors(data))
		. contains_exactly_in_any_order(
			[
				"actor 1: 'speed' must be at least 0",
				"actor 1: 'detection' must be at least 0",
				"actor 1: 'damage' must be at least 0",
				"actor 1: 'reach' must be at least 0",
				"actor 1: 'cooldown_ticks' must be at least 0",
			]
		)
	)


func test_an_actor_without_health_is_refused() -> void:
	var data := _recording()
	data["actors"][0]["max_health"] = 0

	assert_array(_errors(data)).contains_exactly(["actor 1: 'max_health' must be at least 1"])


func test_arrows_all_around_need_a_speed_and_a_preparation() -> void:
	for missing: String in ["arrow_speed", "prepare_ticks"]:
		var data := _recording()
		var attack := {"damage": 1, "reach": 5, "cooldown_ticks": 0, "directions": 4}
		attack.merge({"arrow_speed": 5, "prepare_ticks": 5})
		attack.erase(missing)
		data["actors"][0]["attack"] = attack

		assert_array(_errors(data)).contains_exactly(
			["actor 1: 'directions' above 1 needs 'arrow_speed' and 'prepare_ticks'"]
		)


func test_only_a_heal_gives_health_and_it_does_nothing_else() -> void:
	var blow := {"damage": 1, "reach": 5, "cooldown_ticks": 0}
	var only_there := "actor 1: 'healing' must be above 0 in 'heal', and only there"
	var nothing_else := "actor 1: 'heal' has no 'damage' and no 'arrow_speed'"
	var cases := [
		["attack", blow.merged({"healing": 1}), [only_there]],
		["heal", blow.merged({"damage": 0}, true), [only_there]],
		["heal", blow.merged({"healing": 1}), [nothing_else]],
		["heal", {"damage": 0, "healing": 1, "reach": 5, "cooldown_ticks": 0}, []],
	]
	for each: Array in cases:
		var data := _recording()
		data["actors"][0][each[0]] = each[1]

		assert_array(_errors(data)).contains_exactly(each[2])


func test_an_added_actor_takes_no_room() -> void:
	var data := _recording()
	var actor: Dictionary = data["actors"][0].duplicate(true)
	actor["room"] = [0, 0, 5, 5]
	data["commands"] = [{"tick": 1, "add": actor}]

	assert_array(_errors(data)).contains_exactly(["command 1 add: unknown key 'room'"])


func test_an_added_actor_is_checked_too() -> void:
	var data := _recording()
	var actor: Dictionary = data["actors"][0].duplicate(true)
	actor["speed"] = -1
	data["commands"] = [{"tick": 1, "add": actor}]

	assert_array(_errors(data)).contains_exactly(["command 1: 'speed' must be at least 0"])


func test_a_room_without_a_positive_size_is_refused() -> void:
	for bounds: Array in [[0, 0, 0, 5], [0, 0, 5, -1]]:
		var data := _recording()
		data["bounds"] = bounds

		assert_array(_errors(data)).contains_exactly(
			["run: 'bounds' must have a width and a height above 0"]
		)


func test_an_exit_without_a_positive_radius_is_refused() -> void:
	for radius: float in [0.0, -1.0]:
		var data := _recording()
		data["exit"] = {"position": [1, 1], "radius": radius}

		assert_array(_errors(data)).contains_exactly(["exit: 'radius' must be above 0"])


func test_negative_ticks_are_refused() -> void:
	var data := _recording()
	data["ticks"] = -1

	assert_array(_errors(data)).contains_exactly(["recording: 'ticks' must be at least 0"])


func test_ticks_above_the_limit_are_refused() -> void:
	var data := _recording()
	data["ticks"] = 1_000_000_000_000

	assert_array(_errors(data)).contains_exactly(["recording: 'ticks' must be at most 216000"])


func test_a_recording_at_the_limit_is_accepted() -> void:
	var data := _recording()
	data["ticks"] = 216000

	assert_array(_errors(data)).is_empty()


func test_a_scenario_has_the_same_limits_on_ticks() -> void:
	var data := _recording()
	data.merge({"name": "n", "expect": [{"tick": 0, "events": []}]})
	data["ticks"] = 216001

	assert_array(ScenarioRunner.run(data)).contains(["n: scenario: 'ticks' must be at most 216000"])


func test_an_attack_of_all_zeros_is_read_as_no_attack() -> void:
	var data := _recording()
	var target: Dictionary = data["actors"][0].duplicate(true)
	target["position"] = [4, 1]
	data["actors"].append(target)
	data["commands"] = [{"tick": 1, "actor": 1, "attack": 2}]
	data["actors"][0]["speed"] = 6

	var simulation := Recording.replay(data, DataCheck.new())

	assert_bool(simulation.actor(1).stats.has_attack()).is_false()
	assert_vector(simulation.actor(1).position).is_equal(Vector2(1, 1))


func _errors(data: Dictionary) -> PackedStringArray:
	var check := DataCheck.new()
	Recording.read(data, check)
	return check.errors


func _recording() -> Dictionary:
	var actor := {
		"position": [1, 1],
		"speed": 0,
		"max_health": 1,
		"detection": 0,
		"attack": {"damage": 0, "reach": 0, "cooldown_ticks": 0},
	}
	return {"seed": 1, "bounds": [0, 0, 5, 5], "actors": [actor], "commands": [], "ticks": 1}
