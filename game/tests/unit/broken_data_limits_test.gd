extends GdUnitTestSuite

## The problems that broken data showed, one test each: errors printed, and texts that froze the
## game or filled its memory.

var _history := RunLog.new()
var _capture := ErrorCapture.new(_history)


func before_test() -> void:
	_history.clear()
	OS.add_logger(_capture)


func after_test() -> void:
	OS.remove_logger(_capture)


func test_a_cut_recording_prints_nothing() -> void:
	var check := DataCheck.new()

	assert_dict(Replay.recording_in('{"seed": ', check)).is_empty()
	assert_int(_history.error_count()).is_equal(0)


func test_a_number_too_large_to_hold_prints_nothing() -> void:
	Replay.recording_in('{"seed": 1e999}', DataCheck.new())
	Situation.read('{"seed": 1e999}', DataCheck.new())

	assert_int(_history.error_count()).is_equal(0)


func test_a_text_over_the_limit_is_refused_by_the_replay_too() -> void:
	var check := DataCheck.new()

	Replay.recording_in('{"a": "%s"}' % "a".repeat(Situation.MAX_LENGTH), check)

	assert_array(check.errors).contains_exactly(["recording: the text is too long"])


func test_damaged_packed_commands_print_nothing() -> void:
	var bytes := Marshalls.base64_to_raw(CommandPack.pack([1, 2, 3, 4, 5]))
	bytes[12] = bytes[12] ^ 0xFF
	var check := DataCheck.new()

	CommandPack.unpack(Marshalls.raw_to_base64(bytes), check)
	CommandPack.unpack("H4sIAAAAAAAA", check)

	assert_int(check.errors.size()).is_equal(2)
	assert_int(_history.error_count()).is_equal(0)


## The engine's `decompress_dynamic` never returned from this one.
func test_cut_packed_commands_do_not_freeze_the_game() -> void:
	var cut := (
		"H4sIAAAAAAAAA4uuVkpMLskvUrIy1DPQUUosKUlMzlayMgJxSjJBTKB4rQ5c" + "lTEeVbEAqNyqfE0AAAA+"
	)
	var check := DataCheck.new()

	assert_array(CommandPack.unpack(cut, check)).is_empty()
	assert_int(check.errors.size()).is_equal(1)
	assert_int(_history.error_count()).is_equal(0)


func test_packed_commands_that_unpack_to_something_huge_are_refused() -> void:
	var bytes := PackedByteArray()
	bytes.resize(CommandPack.MAX_BYTES + 1)
	bytes.fill(32)
	var packed := bytes.compress(FileAccess.COMPRESSION_GZIP)
	var check := DataCheck.new()

	assert_array(CommandPack.unpack(Marshalls.raw_to_base64(packed), check)).is_empty()
	assert_int(check.errors.size()).is_equal(1)
	assert_int(_history.error_count()).is_equal(0)


func test_more_commands_than_one_hour_has_ticks_are_refused_at_once() -> void:
	var commands := []
	commands.resize(RunData.MAX_TICKS + 1)
	commands.fill(0)
	var data := _recording()
	data["commands"] = commands

	assert_array(_errors(data)).contains_exactly(["run: at most 216000 commands"])


func test_only_the_first_messages_are_kept() -> void:
	var data := _recording()
	data["commands"] = range(1000)

	assert_int(_errors(data).size()).is_equal(DataCheck.MAX_ERRORS)


func test_more_actors_than_the_game_can_move_are_refused() -> void:
	var data := _recording()
	var actors := []
	actors.resize(RunData.MAX_ACTORS + 1)
	actors.fill(data["actors"][0])
	data["actors"] = actors

	assert_array(_errors(data)).contains_exactly(["run: at most 1000 actors"])


func test_added_actors_count_too() -> void:
	var data := _recording()
	var add := {"tick": 1, "add": data["actors"][0]}
	data["commands"] = []
	data["commands"].resize(RunData.MAX_ACTORS)
	data["commands"].fill(add)

	assert_array(_errors(data)).contains_exactly(["run: at most 1000 actors"])


## It was 23 ms for each actor on the largest floor: half a minute for a crowd.
func test_a_crowd_in_the_walls_of_a_large_floor_is_read_quickly() -> void:
	var rows := PackedStringArray()
	for y in RunData.MAX_FLOOR_SIDE:
		rows.append(".".repeat(RunData.MAX_FLOOR_SIDE))
	rows[0] = "#" + rows[0].substr(1)
	var map := FloorMap.new(Vector2i.ZERO, rows)
	var start := Time.get_ticks_msec()

	for each in RunData.MAX_ACTORS:
		map.nearest(Vector2(-5, -5))

	assert_int(Time.get_ticks_msec() - start).is_less(1000)


func test_the_nearest_floor_is_the_same_as_by_looking_at_every_tile() -> void:
	var rng := Rng.new(5)
	for each in 200:
		var map := _random_floor(rng)
		var point := Vector2(rng.range_float(-4, 12), rng.range_float(-4, 12))
		if each % 2 == 0:
			point = (point * 2).round() / 2

		assert_vector(map.nearest(point)).is_equal(_nearest_of_all(map, point))


func _random_floor(rng: Rng) -> FloorMap:
	var rows := PackedStringArray()
	for y in 8:
		var row := ""
		for x in 8:
			row += FloorMap.FLOOR if rng.range_int(0, 3) == 0 else FloorMap.WALL
		rows.append(row)
	rows[7] = rows[7].substr(1) + FloorMap.FLOOR
	return FloorMap.new(Vector2i(-2, 1), rows)


func _nearest_of_all(map: FloorMap, point: Vector2) -> Vector2:
	if map.is_floor(point):
		return point
	var best := Vector2.INF
	for y in map.rows.size():
		for x in map.rows[y].length():
			var corner := Vector2(map.origin + Vector2i(x, y))
			var candidate := point.clamp(corner, corner + Vector2.ONE)
			var closer := point.distance_squared_to(candidate) < point.distance_squared_to(best)
			if map.is_floor_tile(x, y) and closer:
				best = candidate
	return best


func _errors(data: Dictionary) -> PackedStringArray:
	var check := DataCheck.new()
	Recording.read(data, check)
	return check.errors


func _recording() -> Dictionary:
	var actor := {"position": [1, 1], "speed": 0, "max_health": 1, "detection": 0}
	actor["attack"] = {"damage": 0, "reach": 0, "cooldown_ticks": 0}
	return {"seed": 1, "bounds": [0, 0, 5, 5], "actors": [actor], "commands": [], "ticks": 1}
