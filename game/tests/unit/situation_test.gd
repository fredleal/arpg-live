extends GdUnitTestSuite

const HERO: ActorStats = preload("res://features/hero/hero.tres")
const ENEMY: ActorStats = preload("res://features/enemy/enemy.tres")


func test_copy_and_open_give_the_same_hash() -> void:
	var world := _fight(120)
	# A destination with all its digits, as a developer or an older game may send.
	world.send(SimCommand.move(1, Vector2(1.0 / 3.0, -2.0 / 7.0)))
	world.step()
	var opened := _new_world()

	assert_array(opened.open(_read(_copy(world)))).is_empty()

	assert_str(StateHash.of(opened.simulation)).is_equal(StateHash.of(world.simulation))
	assert_bool(opened.paused).is_true()


func test_an_opened_game_goes_on_and_can_be_copied_again() -> void:
	var opened := _new_world()
	opened.open(_read(_copy(_fight(60))))

	opened.send(SimCommand.move(1, Vector2(-3, -3)))
	opened.step()
	var again := _new_world()
	again.open(_read(_copy(opened)))

	assert_int(again.simulation.tick_count).is_equal(61)
	assert_str(StateHash.of(again.simulation)).is_equal(StateHash.of(opened.simulation))


func test_the_text_starts_with_a_summary_a_person_can_read() -> void:
	var text := _copy(_fight(10))

	assert_str(text).starts_with(
		'{\n"situation": {\n  "format": 1,\n  "summary": [\n    "tick 10",'
	)
	assert_str(text).contains('"actor 1: position (').contains("health 100/100, order move")


func test_a_minute_of_holding_the_pointer_fits_in_an_issue() -> void:
	var world := _fight(3600)

	var text := _copy(world)
	var opened := _new_world()

	assert_int(text.length()).is_less_equal(Situation.ISSUE_LIMIT)
	assert_array(opened.open(_read(text))).is_empty()
	assert_str(StateHash.of(opened.simulation)).is_equal(StateHash.of(world.simulation))


func test_numbers_come_from_the_text_not_from_the_game() -> void:
	var data := JSON.parse_string(_copy(_fight(10))) as Dictionary
	data["actors"][0]["max_health"] = 7
	var opened := _new_world()

	opened.open(_read(JSON.stringify(data)))

	assert_int(opened.simulation.actor(1).health.maximum).is_equal(7)


func test_the_text_is_a_scenario_once_it_expects_something() -> void:
	var data := JSON.parse_string(_copy(_fight(3600))) as Dictionary
	data["expect"] = [{"tick": 3600, "actor": 1, "health": 100}]

	assert_array(ScenarioRunner.run(data)).is_empty()


func test_broken_texts_are_refused() -> void:
	var good := JSON.parse_string(_copy(_fight(10))) as Dictionary
	var broken := {
		"not a JSON object": ["", "hello", "[1]", _copy(_fight(10)).left(200)],
		"missing 'situation'": [_without(good, "situation")],
		"unknown format": [_with(good, "situation", {"format": 2, "hash": "x"})],
		"missing 'hash'": [_with(good, "situation", {"format": 1})],
		"missing 'actors'": [_without(good, "actors")],
		"'commands'": [_with(good, "commands", "@@@@"), _with(good, "commands", "AAAA")],
		"too long": [" ".repeat(Situation.MAX_LENGTH + 1)],
	}
	for message: String in broken:
		for text: String in broken[message]:
			var check := DataCheck.new()
			Situation.read(text, check)
			assert_str("\n".join(check.errors)).contains(message)


func test_a_world_refuses_a_situation_and_changes_nothing() -> void:
	var world := _fight(10)
	var before := StateHash.text(world.simulation)
	var data := _read(_copy(world))
	data["actors"].pop_back()
	data["actors"][0].erase("hunts")

	assert_array(world.open(data)).is_not_empty()
	assert_str(StateHash.text(world.simulation)).is_equal(before)


func test_a_game_with_developer_commands_is_recorded_from_its_first_tick() -> void:
	var world := _new_world()
	world.allows_developer = true
	world.start(Rect2(-8, -8, 16, 16))
	world.simulation.add_actor(HERO, Vector2.ZERO)

	world.step()

	assert_int(world.recording()["ticks"]).is_equal(1)


func test_the_text_tells_what_happened_and_opens_with_or_without_it() -> void:
	var world := _fight(10)
	var lines := {"events": ["tick 3: actor 2 died"], "errors": ["tick 4: error: broke"]}
	var text := Situation.write(world.recording(), world.simulation, lines)
	var told := JSON.parse_string(text)["situation"] as Dictionary

	assert_array(told["events"]).is_equal(lines["events"])
	assert_array(told["errors"]).is_equal(lines["errors"])
	for each: String in [text, _copy(world)]:
		assert_array(_new_world().open(_read(each))).is_empty()


func test_over_the_limit_the_oldest_lines_go_first_and_the_recording_stays() -> void:
	var world := _fight(10)
	var filler := "x".repeat(2000)
	var lines := {"events": [], "errors": []}
	for tick in range(1, 41):
		var key: String = "events" if tick % 2 else "errors"
		lines[key].append("tick %d: %s" % [tick, filler])

	var text := Situation.write(world.recording(), world.simulation, lines)

	var told := JSON.parse_string(text)["situation"] as Dictionary
	var kept: Array = told["events"] + told["errors"]
	var ticks := kept.map(func(line: String) -> int: return line.get_slice(" ", 1).to_int())
	assert_int(text.length()).is_less_equal(Situation.ISSUE_LIMIT)
	assert_array(ticks).contains([40]).not_contains([1])
	assert_int(ticks.min()).is_equal(41 - ticks.size())
	assert_int(RunData.command_list(_read(text), DataCheck.new()).size()).is_equal(10)
	assert_int(lines["events"].size()).is_equal(20)


func test_lines_stay_when_the_recording_alone_is_over_the_limit() -> void:
	var world := _fight(1)
	var recording := world.recording()
	recording["actors"] = range(1000).map(
		func(_i: int) -> Dictionary: return recording["actors"][0]
	)

	var text := Situation.write(recording, world.simulation, {"events": ["tick 1: kept"]})

	assert_int(text.length()).is_greater(Situation.ISSUE_LIMIT)
	assert_str(text).contains("tick 1: kept")


## A hero whose destination changes every tick, as with a held pointer, and an enemy.
func _fight(ticks: int) -> World:
	var world := _new_world()
	world.start(Rect2(-8, -8, 16, 16))
	world.simulation.add_actor(HERO, Vector2(-2, 2))
	var harmless: ActorStats = ENEMY.duplicate(true)
	harmless.attack.damage = 0
	world.simulation.hunt(world.simulation.add_actor(harmless, Vector2(7, -7)), 1)
	world.record()
	var orders: HeroOrders = auto_free(HeroOrders.new())
	orders.world = world
	orders.actor_id = 1
	var rng := Rng.new(1)
	for tick in ticks:
		var to := Vector2(rng.range_float(-7, 7), rng.range_float(-7, 7))
		orders.move_to(to)
		world.step()
	return world


func _new_world() -> World:
	return auto_free(World.new())


func _copy(world: World) -> String:
	return Situation.write(world.recording(), world.simulation, {"version": "abc", "scene": "test"})


func _read(text: String) -> Dictionary:
	var check := DataCheck.new()
	var situation := Situation.read(text, check)
	assert_array(check.errors).is_empty()
	return situation.get("recording", {})


func _without(data: Dictionary, key: String) -> String:
	var copy := data.duplicate()
	copy.erase(key)
	return JSON.stringify(copy)


func _with(data: Dictionary, key: String, value: Variant) -> String:
	var copy := data.duplicate()
	copy[key] = value
	return JSON.stringify(copy)
