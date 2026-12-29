extends GdUnitTestSuite

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const SEED := 3


func test_the_same_seed_gives_the_same_torches() -> void:
	assert_array(_torches(SEED)).is_equal(_torches(SEED))
	assert_array(_torches(SEED)).is_not_equal(_torches(SEED + 1))


func test_every_torch_hangs_beside_a_door_and_faces_the_camera() -> void:
	for seed_value in range(1, 21):
		var dungeon := DungeonGenerator.generate(RULES, seed_value)
		var map := dungeon.floor_map()
		var torches := TorchPlan.of(map, dungeon.rooms, seed_value)

		assert_int(torches.size()).is_greater_equal(dungeon.rooms.size() / 2)
		for torch: Vector3 in torches:
			assert_bool(_is_beside_a_door(map, dungeon.rooms, torch)).is_true()
			# A wall that is cut down would leave its torch in the air.
			assert_object(_wall_behind(map, torch)).is_not_null()


func test_only_the_nearest_torches_are_lit() -> void:
	var torches: Array[Vector3] = [
		Vector3(20, 1, 0), Vector3(1, 1, 0), Vector3(9, 1, 0), Vector3(2, 1, 0)
	]

	var lit := TorchPlan.lit(torches, Vector2.ZERO, 2, 3.0)

	assert_array(lit.keys()).contains_exactly_in_any_order([1, 3])
	assert_float(lit[1]).is_equal(1.0)


## So no light jumps on or off while the hero walks.
func test_a_torch_fades_out_as_the_next_one_comes_as_near() -> void:
	var torches: Array[Vector3] = [Vector3(5, 1, 0), Vector3(-6.5, 1, 0)]

	assert_float(TorchPlan.lit(torches, Vector2.ZERO, 1, 3.0)[0]).is_equal_approx(0.5, 0.01)
	assert_float(TorchPlan.lit(torches, Vector2(-0.75, 0), 1, 3.0)[0]).is_equal(0.0)


func test_with_fewer_torches_than_lights_all_are_lit() -> void:
	var lit := TorchPlan.lit([Vector3(30, 1, 0)] as Array[Vector3], Vector2.ZERO, 3, 3.0)

	assert_float(lit[0]).is_equal(1.0)


func _torches(seed_value: int) -> Array[Vector3]:
	var dungeon := DungeonGenerator.generate(RULES, seed_value)
	var torches: Array[Vector3] = []
	torches.assign(TorchPlan.of(dungeon.floor_map(), dungeon.rooms, seed_value).keys())
	return torches


func _is_beside_a_door(map: FloorMap, rooms: Array[Rect2i], torch: Vector3) -> bool:
	var at := Vector2(torch.x, torch.z)
	for room: Rect2i in rooms:
		for door: Rect2i in Doorways.of(map, room):
			if Doorways.middle(map, door).distance_to(at) <= TorchPlan.BESIDE + 1.0:
				return true
	return false


## The wall that the flame is right in front of, if the camera sees it and it is never cut down.
func _wall_behind(map: FloorMap, torch: Vector3) -> Variant:
	var tile := Vector2i(Vector2(torch.x, torch.z).floor())
	for side: Vector2i in TorchPlan.SIDES:
		if DecorationPlan.is_far_wall(map, tile - side):
			return tile - side
	return null
