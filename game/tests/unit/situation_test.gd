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
