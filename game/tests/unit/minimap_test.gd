extends GdUnitTestSuite

const SCENE: PackedScene = preload("res://features/minimap/minimap.tscn")
const WALK := "res://tests/scenes/dungeon_walk.tscn"
const EXPLORED := "res://tests/scenes/minimap.tscn"
## A long floor: the far end is out of range from the near one.
const ROWS: PackedStringArray = ["........................"]
const SCREENS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(720, 720), Vector2i(720, 1280), Vector2i(720, 1558)
]


func test_the_image_changes_only_when_something_new_is_seen() -> void:
	var world := _world()
	var map := _minimap(world)
	var version := map.changes

	map.refresh()
	assert_int(map.changes).is_equal(version)
	world.simulation.actor(1).position = Vector2(12.5, 0.5)
	map.refresh()
	assert_int(map.changes).is_equal(version + 1)


func test_shows_the_exit_only_once_seen() -> void:
	var world := _world()
	var map := _minimap(world)
	map.exit = Vector2(22.5, 0.5)
	var marker: Control = map.find_child("Exit")

	map.refresh()
	assert_bool(marker.visible).is_false()
	world.simulation.actor(1).position = Vector2(20.5, 0.5)
	map.refresh()
	assert_bool(marker.visible).is_true()


func test_a_new_floor_forgets_what_was_seen() -> void:
	var world := _world()
	var map := _minimap(world)
	world.simulation.actor(1).position = Vector2(20.5, 0.5)
	map.refresh()

	world.simulation.floor_map = FloorMap.new(Vector2i.ZERO, ROWS)
	world.simulation.actor(1).position = Vector2(0.5, 0.5)
	map.refresh()

	assert_bool(map.seen.has(Vector2i(20, 0))).is_false()


func test_a_run_without_walls_has_no_map() -> void:
	var world := _world()
	var map := _minimap(world)
	world.simulation.floor_map = null

	map.refresh()

	assert_bool(map.visible).is_false()


func test_a_tap_on_the_map_does_not_walk() -> void:
	var scene := scene_runner(WALK)
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	var box: Control = scene.find_child("Box")

	PointerInput.click(box.get_viewport(), box.get_global_rect().get_center())
	await scene.simulate_frames(2)
	# Drawn frames do not have to bring a tick, and an order counts from the next one.
	world.step()

	assert_int(world.simulation.actor(1).order).is_equal(SimActor.Order.NONE)


func test_covers_no_button_readout_or_hero_on_wide_and_upright_screens() -> void:
	for screen: Vector2i in SCREENS:
		var viewport: SubViewport = auto_free(SubViewport.new())
		viewport.size = screen
		add_child(viewport)
		var scene: Node = (load(WALK) as PackedScene).instantiate()
		viewport.add_child(scene)
		await get_tree().process_frame
		var box := (scene.find_child("Box") as Control).get_global_rect()
		# The menu and developer buttons, the status line, and the hero in the middle.
		var taken: Array[Rect2] = [
			Rect2(16, 16, 144, 88),
			Rect2(screen.x - 160, 16, 144, 88),
			(scene.find_child("Seed", true, false) as Control).get_global_rect(),
			Rect2(Vector2(screen) / 2 - Vector2(60, 100), Vector2(120, 160)),
		]

		assert_bool(Rect2(Vector2.ZERO, screen).encloses(box)).is_true()
		for each: Rect2 in taken:
			assert_bool(box.intersects(each)).override_failure_message("%s" % screen).is_false()


func test_the_test_scene_opens_partly_explored_with_the_exit_seen() -> void:
	var scene := scene_runner(EXPLORED)
	await scene.simulate_frames(2)

	var map: Minimap = scene.find_child("Minimap")
	var floor_tiles := "".join(map.seen.map.rows).count(FloorMap.FLOOR)
	assert_bool((map.find_child("Exit") as Control).visible).is_true()
	assert_int(map.seen.count()).is_between(1, floor_tiles - 1)


func test_the_exit_sign_stays_off_the_map_on_wide_and_upright_screens() -> void:
	for screen: Vector2i in SCREENS:
		var viewport: SubViewport = auto_free(SubViewport.new())
		viewport.size = screen
		add_child(viewport)
		var scene: Node = (load(WALK) as PackedScene).instantiate()
		viewport.add_child(scene)
		await get_tree().process_frame
		var camera: IsoCamera = scene.find_child("IsoCamera")
		var exit: ExitMarker = scene.find_child("ExitMarker")
		var box: Control = scene.find_child("Box")
		var sign_label: Label = exit.get_node("Layer/Sign")
		# Out of view: to the bottom right, below, and to the right.
		for toward: Vector2 in [Vector2(1, 1), Vector2(0.1, 1), Vector2(1, 0.1)]:
			var point := camera.project_ray_origin(Vector2(screen) / 2 + toward * 3000)
			var ground := FloorPoint.under(camera, camera.unproject_position(point))
			exit.show_at(ground)
			await get_tree().process_frame
			var overlaps := sign_label.get_global_rect().intersects(box.get_global_rect())
			assert_bool(overlaps).override_failure_message("%s %s" % [screen, toward]).is_false()


func test_a_situation_of_the_test_scene_replays_as_it_was() -> void:
	var scene := scene_runner(EXPLORED)
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	var copy: World = auto_free(World.new())
	copy.opens_any_run = true

	assert_array(copy.open(world.recording())).is_empty()

	assert_str(StateHash.of(copy.simulation)).is_equal(StateHash.of(world.simulation))
	assert_bool(copy.simulation.actor(1).invincible).is_true()


func _world() -> World:
	var world: World = auto_free(World.new())
	world.start(Rect2(0, 0, 24, 1))
	world.simulation.floor_map = FloorMap.new(Vector2i.ZERO, ROWS)
	world.simulation.add_actor(DungeonRun.HERO_STATS, Vector2(0.5, 0.5))
	return world


func _minimap(world: World) -> Minimap:
	var map: Minimap = auto_free(SCENE.instantiate())
	add_child(map)
	map.follow(world, 1)
	return map


func test_each_thing_on_the_map_has_its_own_shape() -> void:
	var world := _world()
	world.simulation.add_chest(Vector2(2.5, 0.5), PackedInt32Array(), DropTable.new())
	world.simulation.add_chest(Vector2(3.5, 0.5), PackedInt32Array(), DropTable.new())
	world.simulation.chests[1].opened = true
	var map := _minimap(world)
	map.exit = Vector2(4.5, 0.5)
	map.refresh()

	var shapes := {}
	for mark: MapMark in map.find_children("*", "MapMark", true, false):
		if mark.visible:
			shapes[mark.shape] = true

	# The hero, the exit, a shut chest and an opened one.
	assert_int(shapes.size()).is_equal(4)
