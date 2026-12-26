extends GdUnitTestSuite
## Rooms with waves: what the scenarios cannot say, such as places, recordings and the test scene.

const ENEMY: ActorStats = preload("res://features/enemy/enemy.tres")
const CHARGER: ActorStats = preload("res://features/charger/charger.tres")
const ROWS: Array[String] = ["########", "#......#", "#......#", "#......#", "########"]

var _simulation: Simulation


func before_test() -> void:
	_simulation = Simulation.new(7, Rect2(0, 0, 8, 5))
	_simulation.floor_map = FloorMap.new(Vector2i.ZERO, PackedStringArray(ROWS))
	_simulation.add_actor(ENEMY, Vector2(2.5, 2.5))
	var wave := Wave.new()
	wave.enemies = [ENEMY, ENEMY]
	var plan := WavePlan.new()
	plan.waves = [wave]
	plan.min_distance = 3.0
	plan.margin = 0.5
	_simulation.waves.add(Rect2i(1, 1, 6, 3), plan)
	_simulation.waves.wins = true


func test_every_warning_is_far_from_the_hero_and_comes_first() -> void:
	_simulation.step()

	var arena := _simulation.waves.arenas[0]
	assert_array(arena.warnings).has_size(2)
	for warning: Dictionary in arena.warnings:
		var away: float = _simulation.actor(1).position.distance_to(warning["at"])
		assert_float(away).is_greater_equal(3.0)
	assert_object(_simulation.actor(2)).is_null()


func test_no_enemy_arrives_on_a_hero_who_walked_to_its_warning() -> void:
	_simulation.step()
	var warned: Vector2 = _simulation.waves.arenas[0].warnings[0]["at"]
	_simulation.actor(1).position = warned

	for tick in 200:
		_simulation.step()
		for each: SimActor in _simulation.actors().slice(1):
			if each.first_tick == _simulation.tick_count + 1:
				assert_float(each.position.distance_to(warned)).is_greater_equal(3.0)

	assert_array(_simulation.actors()).has_size(3)


func test_a_recording_of_a_run_with_waves_replays_to_the_same_state() -> void:
	var data := Recording.of_start(_simulation)
	for tick in 90:
		_simulation.step()
	data["ticks"] = 90
	var check := DataCheck.new()

	var replayed := Recording.replay(data, check)

	assert_array(check.errors).is_empty()
	assert_str(StateHash.text(replayed)).is_equal(StateHash.text(_simulation))


func test_the_test_scene_shows_the_warnings_of_a_shut_room() -> void:
	var runner := scene_runner("res://tests/scenes/waves.tscn")

	await runner.simulate_frames(10)

	var view: WaveView = runner.scene().get_node("WaveView")
	assert_int(view.shown()).is_equal(3)


func test_a_room_that_reaches_beyond_the_floor_is_refused() -> void:
	var data := Recording.of_start(_simulation)
	data["ticks"] = 0
	data["waves"][0]["area"] = [1, 1, 100000, 100000]
	var check := DataCheck.new()

	Recording.read(data, check)

	assert_array(check.errors).contains(["waves 1: 'area' must be inside 'bounds'"])


func test_a_run_opened_in_the_test_scene_shows_its_arrivals() -> void:
	var runner := scene_runner("res://tests/scenes/waves.tscn")
	var world: World = runner.scene().get_node("World")
	world.record()
	var data := world.recording()
	data["ticks"] = 600
	assert_array(world.play(data)).is_empty()
	await runner.simulate_frames(2)

	# By hand, past the warnings: a frame is not always one tick.
	for tick in 90:
		world.step()
	await runner.simulate_frames(2)

	assert_int(runner.scene().get_node("Bodies").get_child_count()).is_equal(3)


func test_the_minimap_remembers_the_floor_when_a_door_changes_it() -> void:
	var world: World = auto_free(World.new())
	add_child(world)
	world.start(_simulation.bounds)
	world.simulation.floor_map = _simulation.floor_map
	world.simulation.add_actor(ENEMY, Vector2(2.5, 2.5))
	var minimap: Minimap = auto_free(load("res://features/minimap/minimap.tscn").instantiate())
	add_child(minimap)
	minimap.follow(world, 1)
	var seen := minimap.seen

	DoorRules.set_tiles(world.simulation, [Vector2i(6, 1)], FloorMap.WALL)
	minimap.refresh()

	assert_object(minimap.seen).is_same(seen)
	assert_object(minimap.seen.map).is_same(world.simulation.floor_map)


func test_a_room_stays_open_while_a_body_is_in_its_doorway() -> void:
	var area := Rect2i(1, 1, 3, 3)
	var there := _simulation.add_actor(ENEMY, Vector2(4.5, 2.5))

	assert_bool(DoorRules.are_clear(_simulation, area)).is_false()

	_simulation.actor(there).position = Vector2(6.5, 2.5)
	assert_bool(DoorRules.are_clear(_simulation, area)).is_true()


func test_a_charge_across_a_door_that_shuts_ends_at_the_door() -> void:
	var charger := _simulation.actor(_simulation.add_actor(CHARGER, Vector2(1.5, 1.5)))
	charger.aim = Vector2.RIGHT
	ChargerRules.aim(_simulation, charger)
	charger.charge.phase = Charge.Phase.RUN

	DoorRules.set_tiles(_simulation, [Vector2i(4, 1)], FloorMap.WALL)
	for tick in 120:
		_simulation.tick_count += 1
		if ChargerRules.runs(charger):
			ChargerRules.act(_simulation, charger)

	assert_bool(ChargerRules.runs(charger)).is_false()
	assert_float(charger.position.x).is_equal_approx(4.0, 0.01)
