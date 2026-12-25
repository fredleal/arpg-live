extends GdUnitTestSuite

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")


func test_the_same_seed_places_the_same_decorations() -> void:
	var map := DungeonGenerator.generate(RULES, 3).floor_map()

	assert_str(_text(map, 3)).is_equal(_text(map, 3))
	assert_str(_text(map, 3)).is_not_equal(_text(map, 4))


func test_a_dungeon_gets_every_kind() -> void:
	var map := DungeonGenerator.generate(RULES, 1).floor_map()
	var kinds: Dictionary[int, bool] = {}
	for each: Decoration in DecorationPlan.of(map, DungeonLooks.ALL[0], 1):
		kinds[each.kind] = true

	assert_int(kinds.size()).is_equal(Decoration.Kind.size())


func test_decorations_stand_where_they_block_and_hide_nothing() -> void:
	for seed_value in 20:
		var map := DungeonGenerator.generate(RULES, seed_value).floor_map()
		for each: Decoration in DecorationPlan.of(map, DungeonLooks.of(seed_value), seed_value):
			_check(map, each)


func test_a_column_never_stands_in_front_of_floor() -> void:
	var map := FloorMap.new(Vector2i.ZERO, PackedStringArray(["....", ".##.", "....", "...."]))

	assert_bool(DecorationPlan.is_far_wall(map, Vector2i(1, 1))).is_false()


func test_a_column_may_stand_on_the_far_wall_of_a_room() -> void:
	var map := FloorMap.new(Vector2i.ZERO, PackedStringArray(["####", "####", "####", "...."]))

	assert_bool(DecorationPlan.is_far_wall(map, Vector2i(2, 2))).is_true()


func _check(map: FloorMap, each: Decoration) -> void:
	match each.kind:
		Decoration.Kind.COLUMN:
			assert_bool(DecorationPlan.is_far_wall(map, each.tile)).is_true()
		Decoration.Kind.BANNER:
			assert_bool(map.is_floor_tile(each.tile.x, each.tile.y)).is_false()
			assert_float(each.transform.origin.y).is_less(WallCut.HEIGHT)
		_:
			assert_bool(map.is_floor_tile(each.tile.x, each.tile.y)).is_true()
			# Under the warnings, which start 4 cm above the floor.
			assert_float(each.transform.origin.y).is_less(0.03)


func _text(map: FloorMap, seed_value: int) -> String:
	var lines := PackedStringArray()
	for each: Decoration in DecorationPlan.of(map, DungeonLooks.ALL[0], seed_value):
		lines.append("%d %s" % [each.kind, each.transform])
	return "\n".join(lines)
