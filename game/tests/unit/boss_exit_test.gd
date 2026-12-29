extends GdUnitTestSuite
## The boss that guards the exit of a dungeon: its room, the shut exit on the screen, the sound of
## its opening, its health and the lanes that end at walls.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const SEEDS := 30


func test_the_room_of_the_exit_fills_its_cell_and_holds_only_the_boss() -> void:
	for seed_value in range(1, SEEDS + 1):
		var dungeon := DungeonGenerator.generate(RULES, seed_value)
		var room := dungeon.rooms[dungeon.exit_room]

		assert_that(room.size).is_equal(Vector2i(13, 13))
		assert_int(dungeon.enemies[dungeon.exit_room].size()).is_equal(1)
		assert_array(DungeonFaults.of(RULES, dungeon)).is_empty()


func test_a_small_room_or_a_second_enemy_beside_the_boss_is_a_fault() -> void:
	var dungeon := DungeonGenerator.generate(RULES, 1)
	dungeon.enemies[dungeon.exit_room].append(dungeon.exit + Vector2(3, 3))
	dungeon.rooms[dungeon.exit_room] = dungeon.rooms[dungeon.exit_room].grow(-1)

	var faults := DungeonFaults.of(RULES, dungeon)

	assert_array(faults).contains(
		["the room of the boss is too small", "the room of the boss holds not just the boss"]
	)


func test_the_boss_keeps_to_its_room_guards_the_exit_and_is_recorded() -> void:
	var dungeon := DungeonGenerator.generate(RULES, 1)
	var simulation := _simulation(dungeon)
	var boss := simulation.actor(simulation.exit_guard)

	assert_object(boss.stats).is_same(RULES.boss)
	assert_that(boss.room).is_equal(Rect2(dungeon.rooms[dungeon.exit_room]))
	assert_bool(Outcome.is_shut(simulation)).is_true()
	var check := DataCheck.new()
	var data := Recording.of_start(simulation)
	data["ticks"] = 0
	var again := Recording.read(data, check).simulation
	assert_array(check.errors).is_empty()
	assert_int(again.exit_guard).is_equal(simulation.exit_guard)


func test_a_guard_that_is_the_hero_or_nobody_is_refused() -> void:
	var data := Recording.of_start(_simulation(DungeonGenerator.generate(RULES, 1)))
	data["ticks"] = 0
	for guard: int in [0, 1, 999]:
		data["exit"]["guard"] = guard
		var check := DataCheck.new()

		var run := Recording.read(data, check)

		assert_array(check.errors).is_not_empty()
		assert_bool(Outcome.is_shut(run.simulation)).is_false()


func test_the_health_of_the_boss_shows_only_while_the_hero_is_in_its_room() -> void:
	var simulation := _simulation(DungeonGenerator.generate(RULES, 1))

	assert_object(BossRules.fighting_guard(simulation, 1)).is_null()

	simulation.actor(1).position = simulation.exit_point
	var boss := simulation.actor(simulation.exit_guard)
	assert_object(BossRules.fighting_guard(simulation, 1)).is_same(boss)

	boss.health.apply_damage(boss.health.maximum)
	assert_object(BossRules.fighting_guard(simulation, 1)).is_null()


func test_the_marker_shows_that_the_exit_is_shut() -> void:
	var marker: ExitMarker = auto_free(
		load("res://features/dungeon/exit_marker.tscn").instantiate()
	)
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	marker.camera = camera
	add_child(marker)

	marker.show_shut(true)
	assert_bool(marker.get_node("Bars").visible).is_true()
	assert_str(marker.get_node("Layer/Sign").text).is_equal("EXIT_SHUT")

	marker.show_shut(false)
	assert_bool(marker.get_node("Bars").visible).is_false()
	assert_str(marker.get_node("Layer/Sign").text).is_equal("EXIT")

	marker.show_shut(false, 24)
	assert_str(marker.get_node("Layer/Sign").text).contains("24")


func test_the_exit_that_opens_is_heard_once_instead_of_the_death() -> void:
	var world: World = auto_free(World.new())
	add_child(world)
	world.start(Rect2(0, 0, 10, 10), 1)
	var hero := world.simulation.add_actor(DungeonRun.HERO_STATS, Vector2(1, 1))
	world.simulation.exit_point = Vector2(9, 9)
	world.simulation.exit_radius = 1.0
	world.simulation.exit_guard = world.simulation.add_actor(RULES.boss, Vector2(5, 5))
	var sounds: FightSounds = auto_free(
		load("res://features/sound/fight_sounds.tscn").instantiate()
	)
	sounds.choice_path = create_temp_dir("boss_exit").path_join("sound")
	add_child(sounds)
	sounds.follow(world, hero)
	var heard: Array[SoundMaker.Kind] = []
	sounds.started.connect(heard.append)

	world.send(SimCommand.kill(world.simulation.exit_guard))
	world.simulation.allows_developer = true
	world.step()
	world.step()

	assert_array(heard).is_equal([SoundMaker.Kind.OPEN])


func test_the_lanes_of_the_boss_end_at_the_walls() -> void:
	var simulation := Simulation.new(1, Rect2(0, 0, 8, 3))
	simulation.floor_map = FloorMap.new(Vector2i.ZERO, ["....##..", "....##..", "....##.."])
	var id := simulation.add_actor(RULES.boss, Vector2(1.5, 1.5))
	var boss := simulation.actor(id)
	boss.attack = boss.stats.volley
	boss.preparing = 1
	var lanes: VolleyWarning = auto_free(VolleyWarning.new())
	add_child(lanes)
	lanes.simulation = simulation

	lanes.show_actor(boss, 0)

	# The first lane flies toward +x, the fifth toward -x.
	assert_float(_length(lanes, 0)).is_equal_approx(2.5, 0.1)
	assert_float(_length(lanes, 4)).is_equal_approx(1.5, 0.1)


func _length(lanes: VolleyWarning, index: int) -> float:
	return lanes.get_child(index * 2).basis.get_scale().z


func _simulation(dungeon: Dungeon) -> Simulation:
	var simulation := Simulation.new(1, DungeonRun.bounds_of(dungeon))
	DungeonRun.fill(simulation, dungeon, RULES)
	return simulation


func test_the_test_scene_stops_at_a_warning_of_the_boss_before_a_shut_exit() -> void:
	var scene := scene_runner("res://tests/scenes/boss_exit.tscn")
	await scene.simulate_frames(2)

	var world: World = scene.find_child("World")
	var boss := world.simulation.actor(world.simulation.exit_guard)
	assert_bool(world.paused).is_true()
	assert_int(boss.preparing).is_not_equal(0)
	assert_object(boss.attack).is_same(boss.stats.volley)
	assert_bool((scene.find_child("EnemyHealth") as Label).visible).is_true()
	assert_bool((scene.find_child("Bars") as Node3D).visible).is_true()
