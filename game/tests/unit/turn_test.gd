extends GdUnitTestSuite
## Turning the screen during a run: the fight waits and the hero stands. The menu of an upright
## screen says that the game can be played wide.

const SCENE := "res://tests/scenes/turn.tscn"
const UPRIGHT := Vector2(720, 1560)
const WIDE := Vector2(1560, 720)


func after_test() -> void:
	get_tree().paused = false


func test_a_turn_holds_the_run_for_up_to_one_second() -> void:
	var scene := await _open()
	var world: World = scene.find_child("World")
	var guard: TurnGuard = scene.find_child("TurnGuard")
	guard.see(UPRIGHT)

	guard.see(WIDE)
	var before := world.simulation.tick_count
	await _physics_frames(30)
	assert_int(world.simulation.tick_count).is_equal(before)

	await _physics_frames(45)
	assert_int(world.simulation.tick_count).is_greater(before)
	assert_bool(world.paused).is_false()


func test_the_scene_keeps_its_run_away_from_the_one_of_the_player() -> void:
	var scene: Node = auto_free((load(SCENE) as PackedScene).instantiate())
	add_child(scene)

	var keeper: RunKeeper = scene.find_child("RunKeeper", true, false)

	assert_str(keeper.path).is_equal("user://turn_test/kept_run.json")
	assert_bool(DirAccess.dir_exists_absolute(keeper.path.get_base_dir())).is_true()


func test_a_new_size_of_the_same_shape_holds_nothing() -> void:
	var scene := await _open()
	var world: World = scene.find_child("World")
	var guard: TurnGuard = scene.find_child("TurnGuard")
	guard.see(UPRIGHT)
	# The window of the test is wide, so that was a turn.
	await _physics_frames(75)

	guard.see(UPRIGHT + Vector2(0, -90))

	assert_bool(world.is_held()).is_false()


func test_a_finger_down_at_the_turn_does_not_leave_the_hero_walking() -> void:
	var scene := await _open()
	var world: World = scene.find_child("World")
	var guard: TurnGuard = scene.find_child("TurnGuard")
	var pointer: PointerMove = scene.find_child("PointerMove")
	var orders: HeroOrders = scene.find_child("HeroOrders")
	guard.see(UPRIGHT)
	pointer.handle(_press(Vector2(100, 500)))
	world.step()
	assert_int(orders.hero().order).is_equal(SimActor.Order.MOVE)

	guard.see(WIDE)
	world.step()

	assert_bool(pointer.is_held()).is_false()
	assert_int(orders.hero().order).is_equal(SimActor.Order.NONE)


func test_only_an_upright_touch_screen_is_told_that_it_can_be_wide() -> void:
	var scene := await _open()
	var guard: TurnGuard = scene.find_child("TurnGuard")
	var rows: MenuRows = auto_free(MenuRows.new())
	add_child(rows)

	guard.see(WIDE)
	guard.add_tip(rows)
	guard.touch = false
	guard.see(UPRIGHT)
	guard.add_tip(rows)
	assert_int(rows.get_child_count()).is_equal(0)

	guard.touch = true
	guard.add_tip(rows)
	assert_str((rows.get_child(0) as Label).text).is_equal("TURN_TIP")


func _physics_frames(count: int) -> void:
	for frame in count:
		await get_tree().physics_frame


func _press(at: Vector2) -> InputEventMouseButton:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = at
	press.pressed = true
	return press


func _open() -> GdUnitSceneRunner:
	var scene := scene_runner(SCENE)
	var guard: TurnGuard = scene.find_child("TurnGuard")
	guard.touch = true
	await scene.simulate_frames(2)
	return scene
