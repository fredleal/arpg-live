extends GdUnitTestSuite
## The shapes a room of a dungeon can have, and how often each one is used.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const SEEDS := 30


func test_every_shape_is_used() -> void:
	var walled := {}
	for shape: RoomShapes.Shape in RoomShapes.Shape.values():
		walled[shape] = _walls_in_other_rooms(_only(shape))

	assert_int(walled[RoomShapes.Shape.PLAIN]).is_less(walled[RoomShapes.Shape.PILLARS])
	for shape: RoomShapes.Shape in RoomShapes.Shape.values().slice(1):
		assert_int(walled[shape]).is_greater(walled[RoomShapes.Shape.PLAIN])


func test_the_rooms_of_the_start_and_of_the_exit_stay_open() -> void:
	for shape: RoomShapes.Shape in RoomShapes.Shape.values():
		var rules := _only(shape)
		for seed_value in range(1, SEEDS + 1):
			var dungeon := DungeonGenerator.generate(rules, seed_value)

			assert_array(DungeonFaults.of(rules, dungeon)).is_empty()


func test_a_wall_in_the_room_of_the_exit_is_a_fault() -> void:
	var dungeon := DungeonGenerator.generate(RULES, 1)
	var corner := dungeon.rooms[dungeon.exit_room].position
	dungeon.rows[corner.y][corner.x] = FloorMap.WALL

	assert_array(DungeonFaults.of(RULES, dungeon)).contains(["the start or exit room is not open"])


func test_shapes_need_rooms_they_fit_in() -> void:
	var rules: DungeonRules = RULES.duplicate()
	rules.room_side_min = 6

	assert_str(rules.problem()).contains("room_side_min")


func test_some_weight_is_needed() -> void:
	var rules := _only(RoomShapes.Shape.PLAIN)
	rules.plain_weight = 0

	assert_str(rules.problem()).contains("weight")


func _only(shape: RoomShapes.Shape) -> DungeonRules:
	var rules: DungeonRules = RULES.duplicate()
	var weights: Array[int] = [0, 0, 0, 0, 0]
	weights[shape] = 1
	rules.plain_weight = weights[0]
	rules.pillars_weight = weights[1]
	rules.cut_corners_weight = weights[2]
	rules.inner_wall_weight = weights[3]
	rules.l_shape_weight = weights[4]
	return rules


## The wall tiles inside the rooms, over many dungeons.
func _walls_in_other_rooms(rules: DungeonRules) -> int:
	var walls := 0
	for seed_value in range(1, SEEDS + 1):
		var dungeon := DungeonGenerator.generate(rules, seed_value)
		for room: Rect2i in dungeon.rooms:
			for y in range(room.position.y, room.end.y):
				var row := dungeon.rows[y].substr(room.position.x, room.size.x)
				walls += row.count(FloorMap.WALL)
	return walls
