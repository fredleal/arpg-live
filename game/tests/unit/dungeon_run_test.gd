extends GdUnitTestSuite

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")


func test_reads_the_seed_of_the_address() -> void:
	assert_int(DungeonRun.seed_in("?scene=dungeon_walk&seed=42")).is_equal(42)
	assert_int(DungeonRun.seed_in("?seed=-3")).is_equal(-3)


func test_a_seed_that_is_not_a_number_gives_the_default_one() -> void:
	var queries := ["", "?seed=", "?seed=abc", "?seed=1.5", "?seed=99999999999999999999"]
	for query: String in queries:
		assert_int(DungeonRun.seed_in(query)).is_equal(DungeonRun.DEFAULT_SEED)


func test_puts_the_hero_at_the_start_and_the_enemies_in_their_places() -> void:
	var world: World = auto_free(World.new())
	var dungeon := DungeonGenerator.generate(RULES, 7)

	var hero_id := DungeonRun.start(world, dungeon, RULES, 7)

	var places: Array[Vector2] = [dungeon.start]
	for group: PackedVector2Array in dungeon.enemies:
		places.append_array(Array(group))
	var actors := world.simulation.actors()
	assert_array(actors.map(func(each: SimActor) -> Vector2: return each.position)).is_equal(places)
	assert_int(world.simulation.seed_value).is_equal(7)
	assert_array(world.simulation.floor_map.rows).is_equal(dungeon.rows)
	for each: SimActor in actors.slice(1):
		assert_int(each.prey).is_equal(hero_id)


func test_no_enemy_hunts_the_hero_at_the_start() -> void:
	var world: World = auto_free(World.new())
	DungeonRun.start(world, DungeonGenerator.generate(RULES, 7), RULES, 7)

	world.step()

	for each: SimActor in world.simulation.actors():
		assert_int(each.order).is_equal(SimActor.Order.NONE)


func test_the_rooms_take_the_kinds_of_enemies_in_turn_and_large_groups_a_healer() -> void:
	var world: World = auto_free(World.new())
	var dungeon := DungeonGenerator.generate(RULES, 7)

	DungeonRun.start(world, dungeon, RULES, 7)

	var expected: Array[ActorStats] = []
	for room in range(1, dungeon.rooms.size()):
		var count := dungeon.enemies[room].size()
		if room == dungeon.exit_room:
			expected.append(RULES.boss)
			continue
		for place in count - 1:
			expected.append(RULES.kind_of(room))
		expected.append(RULES.healer if count >= RULES.healer_group else RULES.kind_of(room))
	# By name: a kind that drops weapons is a copy with those of the class of the hero.
	var enemies := world.simulation.actors().slice(1)
	var names := enemies.map(func(each: SimActor) -> String: return _name(each.stats))
	assert_array(names).is_equal(expected.map(_name))
	assert_array(expected).contains([RULES.kind_of(1), RULES.kind_of(2), RULES.kind_of(3)])
	assert_array(expected).contains([RULES.healer])
	assert_object(RULES.kind_of(1)).is_not_same(RULES.kind_of(2))
	assert_object(RULES.kind_of(3)).is_not_same(RULES.kind_of(2))


func _name(stats: ActorStats) -> String:
	var path := stats.resource_path
	return stats.resource_name if path.is_empty() else path.get_file().get_basename()


func test_reaching_the_exit_of_a_run_wins_it() -> void:
	var world: World = auto_free(World.new())
	var dungeon := DungeonGenerator.generate(RULES, 7)
	var hero_id := DungeonRun.start(world, dungeon, RULES, 7)

	world.send(SimCommand.teleport(hero_id, dungeon.exit))

	assert_vector(world.simulation.exit_point).is_equal(dungeon.exit)
	assert_float(world.simulation.exit_radius).is_equal(DungeonRun.EXIT_RADIUS)


func test_the_next_dungeon_follows_a_win_and_the_same_one_a_loss() -> void:
	assert_int(DungeonRun.seed_after(7, Outcome.Result.WON)).is_equal(8)
	assert_int(DungeonRun.seed_after(7, Outcome.Result.LOST)).is_equal(7)
	var last := DungeonRun.MAX_SEED
	assert_int(DungeonRun.seed_after(last, Outcome.Result.WON)).is_equal(-last)
