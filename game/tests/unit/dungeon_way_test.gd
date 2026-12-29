extends GdUnitTestSuite
## The picture shows the way: the floor reads, the sign and the torches lead to the exit.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const SEEDS := 40
## Floors where a door on the way and one off it have the same torch.
const SHARED_TORCH: Array[int] = [105, 200]
## The brightest channel of rock, at most.
const ALMOST_BLACK := 6.0 / 255


func test_in_every_look_the_floor_is_lighter_than_the_walls_and_rock_is_almost_black() -> void:
	for look: DungeonLook in DungeonLooks.ALL:
		var floor_seen := _unlit(look, look.floor_color)
		var wall_seen := _unlit(look, look.wall_color)
		var rock := look.background
		assert_float(floor_seen.get_luminance()).is_greater_equal(wall_seen.get_luminance() * 2)
		assert_float(maxf(rock.r, maxf(rock.g, rock.b))).is_less_equal(ALMOST_BLACK)
		assert_float(rock.get_luminance()).is_less(wall_seen.get_luminance())


func test_the_sign_points_to_a_door_on_the_way_and_not_through_a_wall() -> void:
	for seed_value in range(1, SEEDS):
		var dungeon := DungeonGenerator.generate(RULES, seed_value)
		var map := dungeon.floor_map()
		var guide := ExitGuide.new(map, dungeon.rooms, dungeon.exit)
		var way := FloorWay.of(PathFinder.new(map), map, dungeon.start, dungeon.exit)

		var door := guide.door_from(dungeon.start)

		assert_float(FloorWay.distance(way, door)).is_less(0.01)
		assert_float(door.distance_to(dungeon.start)).is_greater_equal(1.0)


func test_the_sign_waits_until_the_exit_is_known_or_nothing_happens() -> void:
	var guide := _guide()
	var patience := ExitGuide.RULES.patience

	assert_bool(guide.advance(false, Vector2i(1, 1), patience)).is_false()
	assert_bool(guide.advance(false, Vector2i(1, 1), patience - 1)).is_false()
	assert_bool(guide.advance(false, Vector2i(2, 1), 2)).is_false()
	assert_bool(guide.advance(false, Vector2i(2, 1), patience)).is_true()
	# It does not go away again.
	assert_bool(guide.advance(false, Vector2i(3, 1), 1)).is_true()
	assert_bool(_guide().advance(true, Vector2i.ZERO, 0)).is_true()


## A torch that two doors share burns when one of them is on the way, whichever comes first.
func test_a_torch_burns_at_every_door_on_the_way() -> void:
	for seed_value: int in range(1, SEEDS) + SHARED_TORCH:
		var dungeon := DungeonGenerator.generate(RULES, seed_value)
		var map := dungeon.floor_map()
		var way := FloorWay.of(PathFinder.new(map), map, dungeon.start, dungeon.exit)

		var torches := TorchPlan.of(map, dungeon.rooms, seed_value, way, 0)

		assert_bool(torches.values().has(true)).is_true()
		for room: Rect2i in dungeon.rooms:
			for doorway: Rect2i in Doorways.of(map, room):
				var away := FloorWay.distance(way, Doorways.middle(map, doorway))
				var torch := TorchPlan.beside(map, doorway)
				if away <= TorchPlan.ON_WAY and torch.is_finite():
					assert_bool(torches[torch]).is_true()


func test_the_exit_has_one_light_that_reaches_its_doors() -> void:
	var dungeon := DungeonGenerator.generate(RULES, 3)
	var light: DungeonLight = auto_free(
		load("res://features/light/dungeon_light.tscn").instantiate()
	)
	add_child(light)
	var map := dungeon.floor_map()
	var reach := DungeonLight.exit_reach(map, dungeon.rooms, dungeon.exit)

	light.show_places([dungeon.exit], reach)
	light.show_places([dungeon.exit], reach)

	assert_int(light.lights().size()).is_equal(2)
	for doorway: Rect2i in Doorways.of(map, dungeon.rooms[dungeon.exit_room]):
		var door := Doorways.middle(map, doorway)
		var away := light.lights()[1].position.distance_to(Vector3(door.x, 0, door.y))
		assert_float(light.lights()[1].omni_range).is_greater(away)


func test_the_exit_light_takes_the_place_of_a_torch_light() -> void:
	var view: TorchView = auto_free(load("res://features/light/torch_view.tscn").instantiate())
	add_child(view)
	var torches: Array[Vector3] = []
	for index in 20:
		torches.append(Vector3(index, 1, 0))
	view.taken = 1
	view.show_torches(torches)

	view.light_from(Vector2(10, 0))

	var on := view.lights().filter(func(light: OmniLight3D) -> bool: return light.visible)
	assert_int(on.size()).is_less_equal(TorchView.RULES.lights_on - 2)


func _guide() -> ExitGuide:
	var dungeon := DungeonGenerator.generate(RULES, 1)
	return ExitGuide.new(dungeon.floor_map(), dungeon.rooms, dungeon.exit)


## The colour of a surface far from every light of a dungeon.
func _unlit(look: DungeonLook, albedo: Color) -> Color:
	var light := look.ambient_color.srgb_to_linear() * Brightness.AMBIENT
	return Color(albedo.srgb_to_linear() * light, 1.0).linear_to_srgb()
