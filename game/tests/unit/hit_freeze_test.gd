extends GdUnitTestSuite
## The picture stands still for a moment, never more often than the gap, and only the picture.

const FRAME := 1.0 / 60.0

var _freeze: HitFreeze


func before_test() -> void:
	# Outside the tree, so that only the test moves its time.
	_freeze = auto_free(HitFreeze.new())


func after_test() -> void:
	Engine.time_scale = 1.0
	RenderingServer.render_loop_enabled = true


func test_the_frame_of_the_hit_is_drawn_and_then_the_picture_stands() -> void:
	_freeze.start(0.06)

	_freeze._process(FRAME)
	assert_bool(RenderingServer.render_loop_enabled).is_true()
	_freeze._process(FRAME)
	assert_bool(RenderingServer.render_loop_enabled).is_false()


func test_it_goes_on_after_about_its_time() -> void:
	_freeze.start(0.06)

	assert_int(_stood(20)).is_between(3, 4)
	assert_bool(RenderingServer.render_loop_enabled).is_true()


func test_it_never_adds_up() -> void:
	_freeze.start(0.06)
	var stood := _stood(2)
	_freeze.start(0.5)
	stood += _stood(20)

	assert_int(stood).is_between(3, 4)


func test_it_freezes_again_after_the_gap() -> void:
	_freeze.start(0.06)
	_stood(int(HitFreeze.GAP_SECONDS / FRAME) + 1)
	_freeze.start(0.06)

	assert_int(_stood(20)).is_greater(0)


func test_leaving_the_screen_lets_the_picture_go_on() -> void:
	add_child(_freeze)
	_freeze.start(1.0)
	_freeze._process(FRAME)
	_freeze._process(FRAME)

	remove_child(_freeze)

	assert_bool(RenderingServer.render_loop_enabled).is_true()


## A screen that pauses the game on the same hit would never show otherwise.
func test_it_ends_also_while_the_game_is_paused() -> void:
	add_child(_freeze)

	assert_int(_freeze.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)


## The film and the web replay stop the time and step the game by hand: a frame then takes none.
func test_the_picture_never_stands_while_time_is_stopped() -> void:
	Engine.time_scale = 0.0
	_freeze.start(0.06)

	for frame in 3:
		_freeze._process(0.0)

	assert_bool(RenderingServer.render_loop_enabled).is_true()


## Frames in which nothing is drawn, of `frames`.
func _stood(frames: int) -> int:
	var stood := 0
	for frame in frames:
		_freeze._process(FRAME)
		if not RenderingServer.render_loop_enabled:
			stood += 1
	return stood
