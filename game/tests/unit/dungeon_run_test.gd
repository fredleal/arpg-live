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

	var hero_id := DungeonRun.start(world, dungeon, RULES.enemy, 7)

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
	DungeonRun.start(world, DungeonGenerator.generate(RULES, 7), RULES.enemy, 7)

	world.step()

	for each: SimActor in world.simulation.actors():
		assert_int(each.order).is_equal(SimActor.Order.NONE)
