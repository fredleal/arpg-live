extends GdUnitTestSuite
## A dungeon from a seed: the same every time, joined, and fair to the hero at the start.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const SEEDS := 100
## The dungeons of seeds 1 to 20, summed up. The web build must give the same.
const FINGERPRINT := preload("res://tests/scenes/dungeon.gd").FINGERPRINT


func test_the_shipped_numbers_fit_together() -> void:
	assert_str(RULES.problem()).is_empty()


func test_numbers_that_do_not_fit_are_named() -> void:
	var rules: DungeonRules = RULES.duplicate()
	rules.room_side_max = 20

	assert_str(rules.problem()).contains("room_side_max")


func test_an_enemy_that_would_see_into_every_tile_is_a_problem() -> void:
	var rules: DungeonRules = RULES.duplicate()
	rules.enemy = RULES.enemy.duplicate()
	rules.enemy.detection = 12.0

	assert_str(rules.problem()).contains("detection")


func test_more_enemies_than_a_side_of_a_room_is_a_problem() -> void:
	var rules: DungeonRules = RULES.duplicate()
	rules.enemies_max = rules.room_side_min

	assert_str(rules.problem()).contains("enemies_max")


func test_a_healer_that_could_be_alone_is_a_problem() -> void:
	var rules: DungeonRules = RULES.duplicate()
	rules.healer_group = 1

	assert_str(rules.problem()).contains("healer_group")


func test_a_healer_that_would_see_into_every_tile_is_a_problem() -> void:
	var rules: DungeonRules = RULES.duplicate()
	rules.healer = RULES.healer.duplicate()
	rules.healer.detection = 12.0

	assert_str(rules.problem()).contains("detection")


func test_a_group_has_at_most_one_healer_and_never_alone() -> void:
	for count in range(1, RULES.enemies_max + 1):
		var healers := 0
		for place in count:
			healers += int(RULES.kind_at(1, place, count) == RULES.healer)

		assert_int(healers).is_equal(1 if count >= RULES.healer_group else 0)
	assert_object(RULES.kind_at(1, 0, 1)).is_same(RULES.enemy)


func test_two_wide_places_joined_by_one_tile_are_a_narrow_passage() -> void:
	var dungeon := DungeonGenerator.generate(RULES, 1)
	var shifted := PackedStringArray(["..##", "....", "##..", "####"])

	assert_bool(DungeonFaults._has_narrow_floor(shifted, 2)).is_true()
	assert_bool(DungeonFaults._has_narrow_floor(dungeon.rows, 2)).is_false()


func test_the_same_seed_gives_the_same_dungeon() -> void:
	var first := DungeonGenerator.generate(RULES, 7)

	assert_str(DungeonGenerator.generate(RULES, 7).text()).is_equal(first.text())
	assert_str(DungeonGenerator.generate(RULES, 8).text()).is_not_equal(first.text())


func test_the_dungeons_match_the_recorded_fingerprint() -> void:
	assert_str(DungeonGenerator.fingerprint(RULES, 20)).is_equal(FINGERPRINT)


func test_many_dungeons_have_no_faults() -> void:
	for seed_value in range(1, SEEDS + 1):
		var dungeon := DungeonGenerator.generate(RULES, seed_value)

		assert_array(DungeonFaults.of(RULES, dungeon)).is_empty()


func test_a_room_that_cannot_be_reached_is_a_fault() -> void:
	var dungeon := DungeonGenerator.generate(RULES, 1)
	dungeon.rooms.append(Rect2i(0, 0, 1, 1))

	assert_array(DungeonFaults.of(RULES, dungeon)).contains(["a room cannot be reached"])


func test_an_enemy_that_sees_the_start_is_a_fault() -> void:
	var dungeon := DungeonGenerator.generate(RULES, 1)
	var room := 2 if dungeon.exit_room == 1 else 1
	dungeon.enemies[room].append(dungeon.start)

	assert_array(DungeonFaults.of(RULES, dungeon)).contains(["an enemy sees the start"])


func test_the_text_marks_the_start_the_exit_and_the_enemies() -> void:
	var text := DungeonGenerator.generate(RULES, 1).text()

	assert_int(text.count("S")).is_equal(1)
	assert_int(text.count("X")).is_equal(1)
	assert_int(text.count("e")).is_greater_equal(5)


func test_the_floor_of_a_dungeon_is_a_floor_of_the_simulation() -> void:
	var dungeon := DungeonGenerator.generate(RULES, 1)
	var floor_map := dungeon.floor_map()

	assert_bool(floor_map.is_floor(dungeon.start)).is_true()
	assert_bool(floor_map.is_floor(dungeon.exit)).is_true()
