extends GdUnitTestSuite

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")


func test_the_same_seed_places_the_same_decorations() -> void:
	var map := DungeonGenerator.generate(RULES, 3).floor_map()

	assert_str(_text(map, 3)).is_equal(_text(map, 3))
	assert_str(_text(map, 3)).is_not_equal(_text(map, 4))


func test_a_dungeon_gets_every_object_of_its_place() -> void:
	var map := DungeonGenerator.generate(RULES, 1).floor_map()
	for look: DungeonLook in DungeonLooks.ALL:
		var objects: Dictionary[LookObject, bool] = {}
		for each: Decoration in DecorationPlan.of(map, look, 1):
			objects[each.object] = true

		assert_array(objects.keys()).contains_exactly_in_any_order(look.objects)


func test_objects_stand_where_they_block_and_hide_nothing() -> void:
	for seed_value in 20:
		var map := DungeonGenerator.generate(RULES, seed_value).floor_map()
		for look: DungeonLook in DungeonLooks.ALL:
			for each: Decoration in DecorationPlan.of(map, look, seed_value):
				_check(map, each)


func test_a_column_never_stands_in_front_of_floor() -> void:
	var map := FloorMap.new(Vector2i.ZERO, PackedStringArray(["....", ".##.", "....", "...."]))

	assert_bool(DecorationPlan.is_far_wall(map, Vector2i(1, 1))).is_false()


func test_a_column_may_stand_on_the_far_wall_of_a_room() -> void:
	var map := FloorMap.new(Vector2i.ZERO, PackedStringArray(["####", "####", "####", "...."]))

	assert_bool(DecorationPlan.is_far_wall(map, Vector2i(2, 2))).is_true()


func _check(map: FloorMap, each: Decoration) -> void:
	var box := each.transform * each.object.mesh.get_aabb()
	if each.object.place == LookObject.Place.ON_WALL:
		assert_bool(DecorationPlan.is_far_wall(map, each.tile, box.end.y)).is_true()
	elif each.object.place == LookObject.Place.WALL_FACE:
		assert_bool(map.is_floor_tile(each.tile.x, each.tile.y)).is_false()
		assert_float(box.end.y).is_less_equal(WallCut.HEIGHT)
		# Flat on the face: it does not reach into the way.
		var out := maxf(absf(each.transform.origin.x - box.get_center().x), 0.0)
		var deep := minf(box.size.x, box.size.z)
		assert_float(deep).is_less_equal(0.13)
		assert_float(out).is_less(0.6)
	else:
		assert_bool(map.is_floor_tile(each.tile.x, each.tile.y)).is_true()
		# Under the warnings.
		assert_float(box.end.y).is_less(WarningEdge.HEIGHT)


func _text(map: FloorMap, seed_value: int) -> String:
	var lines := PackedStringArray()
	for each: Decoration in DecorationPlan.of(map, DungeonLooks.ALL[0], seed_value):
		lines.append("%s %s" % [each.object.resource_path, each.transform])
	return "\n".join(lines)
