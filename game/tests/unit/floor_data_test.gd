extends GdUnitTestSuite


func test_a_floor_that_does_not_fit_its_bounds_is_refused() -> void:
	var broken := [
		[[0, 0, 2, 1], [".."]],
		[[0, 0, 2.5, 1], ["'bounds' of a floor must be whole numbers"]],
	]
	assert_array(_errors(broken[0][0], [".."])).is_empty()
	assert_str("\n".join(_errors(broken[1][0], [".."]))).contains(broken[1][1][0])
	for rows: Variant in [["."], ["..", ".."], [".x"], [3], "..", ["##"]]:
		assert_array(_errors([0, 0, 2, 1], rows)).is_not_empty()


## A point could slip between them.
func test_floor_tiles_that_touch_only_at_a_corner_are_refused() -> void:
	for rows: Array in [["#.", ".#"], [".#", "#."]]:
		assert_str("\n".join(_errors([0, 0, 2, 2], rows))).contains("touch only at a corner")
	assert_array(_errors([0, 0, 2, 2], ["..", ".#"])).is_empty()


func test_the_floors_of_the_robots_have_no_such_corner() -> void:
	for seed_value in range(2, 200, 2):
		var simulation := Robot.new(Rng.new(seed_value)).fight(seed_value)
		var check := DataCheck.new()
		var data := Recording.of_start(simulation)
		RunData.read(data, check)

		assert_array(check.errors).is_empty()


func test_a_recording_keeps_its_floor() -> void:
	var data := {"seed": 1, "bounds": [-1, 0, 2, 1], "floor": [".#"], "actors": [], "commands": []}
	var run := RunData.read(data, DataCheck.new())

	var recording := Recording.of_start(run.simulation)

	assert_array(recording["floor"]).is_equal([".#"])
	recording["ticks"] = 0
	var text := Situation.write(recording, run.simulation, {})
	assert_array(Situation.read(text, DataCheck.new())["recording"]["floor"]).is_equal([".#"])


func test_a_robot_on_a_floor_with_walls_is_checked() -> void:
	var simulation := Robot.new(Rng.new(2)).fight(2)
	assert_object(simulation.floor_map).is_not_null()
	var check := FightCheck.new(simulation)
	simulation.floor_map = FloorMap.new(Vector2i(100, 100), PackedStringArray(["."]))
	simulation.step()

	assert_str(check.after_tick().get("rule", "")).is_equal("nobody inside a wall")


func _errors(bounds: Array, rows: Variant) -> PackedStringArray:
	var check := DataCheck.new()
	var data := {"seed": 1, "bounds": bounds, "floor": rows, "actors": [], "commands": []}
	RunData.read(data, check)
	return check.errors
