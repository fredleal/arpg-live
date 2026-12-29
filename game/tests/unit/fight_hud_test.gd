extends GdUnitTestSuite

const END_SCENE := "res://tests/scenes/prototype_end.tscn"


func test_the_boss_has_a_bar_and_other_enemies_have_none() -> void:
	var hud := await _shown_hud()
	var bar: BossBar = hud.get_node("EnemyHealth/BossBar")
	var health := Health.new(100)
	health.apply_damage(25)

	hud.show_health(Health.new(10), health, "BOSS_HEALTH")

	assert_bool(bar.visible).is_true()
	assert_float(bar.share()).is_equal(0.75)

	hud.show_health(Health.new(10), health)

	assert_bool(bar.visible).is_false()


func test_the_end_message_ignores_a_click_for_half_a_second() -> void:
	var hud := await _shown_hud()
	var restarts := _count_restarts(hud)

	hud.advance(0.49)
	_click(hud)

	assert_int(restarts.size()).is_equal(0)


func test_one_click_restarts_after_half_a_second() -> void:
	var hud := await _shown_hud()
	var restarts := _count_restarts(hud)

	hud.advance(0.5)
	_click(hud)

	assert_int(restarts.size()).is_equal(1)


func test_a_press_held_when_the_message_appears_does_not_restart() -> void:
	var hud := await _shown_hud()
	var restarts := _count_restarts(hud)
	hud.show_result(Outcome.Result.ONGOING)

	_press(hud, true)
	hud.show_result(Outcome.Result.LOST)
	hud.advance(0.5)
	_press(hud, false)

	assert_int(restarts.size()).is_equal(0)


func test_a_press_started_too_early_does_not_restart_on_release() -> void:
	var hud := await _shown_hud()
	var restarts := _count_restarts(hud)

	_press(hud, true)
	hud.advance(0.5)
	_press(hud, false)

	assert_int(restarts.size()).is_equal(0)


func test_the_dark_layer_covers_the_whole_screen_only_at_the_end() -> void:
	var hud := await _shown_hud()
	var shade: Control = hud.get_node("Shade")
	var screen := hud.get_viewport().get_visible_rect()

	assert_bool(shade.visible).is_true()
	assert_that(shade.get_global_rect()).is_equal(screen)

	hud.show_result(Outcome.Result.ONGOING)

	assert_bool(shade.visible).is_false()


## The HUD of a finished fight, with its clock stopped: only the test advances it.
func _shown_hud() -> FightHud:
	var hud: FightHud = scene_runner(END_SCENE).scene().get_node("Hud")
	hud.set_process(false)
	# The fight starts again by itself in no test here: only the signal is counted.
	for connection: Dictionary in hud.restart_requested.get_connections():
		hud.restart_requested.disconnect(connection.callable)
	await get_tree().process_frame
	# A new message, so that no frame before this one counts.
	hud.show_result(Outcome.Result.ONGOING)
	hud.show_result(Outcome.Result.WON)
	return hud


func _count_restarts(hud: FightHud) -> Array:
	var restarts := []
	hud.restart_requested.connect(func() -> void: restarts.append(true))
	return restarts


func _press(hud: FightHud, pressed: bool) -> void:
	var end: Button = hud.get_node("End")
	var at := hud.get_viewport().get_visible_rect().size * Vector2(0.5, 0.6)
	if end.visible:
		at = end.get_global_rect().get_center()
	hud.get_viewport().push_input(PointerInput.button(at, pressed), true)


func _click(hud: FightHud) -> void:
	_press(hud, true)
	_press(hud, false)
