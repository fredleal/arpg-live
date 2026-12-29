extends GdUnitTestSuite
## Turning the screen during a run: the fight waits, the hero stands, and the first run is told
## once that the game can be played wide.

const SCENE := "res://tests/scenes/turn.tscn"
const UPRIGHT := Vector2(720, 1560)
const WIDE := Vector2(1560, 720)

var _path: String


func before_test() -> void:
	_path = create_temp_dir("turn").path_join("player.json")
	DirAccess.remove_absolute(_path)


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


func test_the_first_upright_run_says_once_that_it_can_be_wide() -> void:
	var scene := await _open()
	var guard: TurnGuard = scene.find_child("TurnGuard")
	guard.see(UPRIGHT)
	await scene.simulate_frames(2)
	assert_bool(guard.tip_is_shown()).is_true()

	guard.close_tip()
	await scene.simulate_frames(2)
	assert_bool(guard.tip_is_shown()).is_false()
	assert_bool(PlayerSave.load_file(_path).options.get(TurnGuard.OPTION, false)).is_true()


func test_a_pause_does_not_take_the_tip_away() -> void:
	var scene := await _open()
	var guard: TurnGuard = scene.find_child("TurnGuard")
	guard.see(UPRIGHT)
	await scene.simulate_frames(2)

	get_tree().paused = true
	await scene.simulate_frames(2)
	assert_bool(guard.tip_is_shown()).is_false()
	get_tree().paused = false
	await scene.simulate_frames(2)

	assert_bool(guard.tip_is_shown()).is_true()


func test_a_later_visit_is_not_told_again() -> void:
	PlayerSave.keep_option(TurnGuard.OPTION, true, _path)
	var scene := await _open()
	var guard: TurnGuard = scene.find_child("TurnGuard")

	guard.see(UPRIGHT)
	await scene.simulate_frames(2)

	assert_bool(guard.tip_is_shown()).is_false()


func test_the_tip_leaves_the_hero_in_the_middle_free() -> void:
	var scene := await _open()
	var guard: TurnGuard = scene.find_child("TurnGuard")
	var tip: Control = guard.get_node("Tip")
	# As wide as on a phone, so that the text wraps as it does there.
	tip.anchor_right = 0.0
	tip.offset_right = 720 - 24
	# A small phone with the bars of its browser, and a phone in full screen.
	for height: float in [1226.0, 1560.0]:
		guard.see(Vector2(720, height))
		await scene.simulate_frames(3)

		var area := tip.get_global_rect()
		var free := area.end.y < height / 2 - 60 or area.position.y > height / 2 + 40
		assert_bool(free).override_failure_message("%s of %d" % [area, height]).is_true()
		assert_float(area.end.y).is_less(height - 300)
		# Where there is room it stays low, within reach of a thumb.
		if height > 1500:
			assert_float(area.end.y).is_equal_approx(height - TurnGuard.ABOVE_BOTTOM, 1.0)


func test_a_wide_run_and_a_screen_without_touch_say_nothing() -> void:
	var scene := await _open()
	var guard: TurnGuard = scene.find_child("TurnGuard")
	guard.see(WIDE)
	await scene.simulate_frames(2)
	assert_bool(guard.tip_is_shown()).is_false()

	guard.touch = false
	guard.see(UPRIGHT)
	await scene.simulate_frames(2)
	assert_bool(guard.tip_is_shown()).is_false()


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
	guard.path = _path
	guard.touch = true
	await scene.simulate_frames(2)
	return scene
