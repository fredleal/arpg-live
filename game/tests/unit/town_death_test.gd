extends "res://tests/unit/town_death_suite.gd"
## The price of a death and of leaving a hunted hero, in the published game.


func test_a_death_is_saved_before_it_is_shown_and_one_button_goes_on() -> void:
	await _enter()
	_world.simulation.actor(Outcome.HERO).health.apply_damage(100000)
	_world.step()
	assert_int(_saved().death.deaths).is_equal(1)

	_game._on_restart_requested()
	await _runner.simulate_frames(2)
	var screen: FateScreen = _game.get_node("FateScreen")
	assert_bool(screen.visible).is_true()
	assert_bool(_world.paused).is_true()
	screen.go_on()

	assert_bool(screen.visible).is_false()
	assert_bool(_world.paused).is_false()
	assert_dict(_saved().death.fate).is_empty()


func test_a_reload_shows_the_same_result_and_rolls_no_more() -> void:
	await _enter()
	_world.simulation.actor(Outcome.HERO).health.apply_damage(100000)
	_world.step()
	var fate := _saved().death.fate

	await _open()
	await _choose("warrior")

	assert_bool((_game.get_node("FateScreen") as FateScreen).visible).is_true()
	assert_dict(_saved().death.fate).is_equal(fate)
	assert_int(_saved().death.deaths).is_equal(1)


func test_leaving_a_hunted_hero_rolls_and_the_pause_says_so() -> void:
	await _enter()
	_hunt()
	var menu: GameMenu = _game.get_node("Menu")
	menu.show_screen(GameMenu.Screen.PAUSE)
	(menu.find_child("Town", true, false) as Button).pressed.emit()
	var texts := menu.find_children("*", "Label", true, false).map(func(l): return l.text)
	assert_array(texts).contains(["LEAVE_HUNTED"])

	(menu.find_child("Leave", true, false) as Button).pressed.emit()

	assert_int(_saved().death.deaths).is_equal(1)


func test_leaving_in_a_quiet_place_costs_nothing() -> void:
	await _enter()
	_world.step()

	_game._on_leave()

	assert_int(_saved().death.deaths).is_equal(0)


func test_a_hunted_run_that_is_kept_rolls_when_another_one_replaces_it() -> void:
	await _enter()
	_hunt()
	_game.get_node("RunKeeper").keep()

	await _open()
	assert_int(_saved().death.deaths).is_equal(0)
	await _choose("warrior")

	assert_int(_saved().death.deaths).is_equal(1)
	assert_bool((_game.get_node("FateScreen") as FateScreen).visible).is_true()


func test_leaving_after_a_win_costs_nothing() -> void:
	await _choose("warrior")
	_game.start(1, DungeonDescent.FLOORS.count())
	(_game.get_node("Town") as Town).close()
	_hunt()
	_world.simulation.winner = Outcome.HERO
	_world.step()

	_game._on_leave()

	assert_int(_saved().death.deaths).is_equal(0)


func test_the_choice_of_class_warns_that_a_new_run_rolls() -> void:
	await _enter()
	_hunt()
	var menu: GameMenu = _game.get_node("Menu")

	menu.show_screen(GameMenu.Screen.CHOICE)

	var texts := menu.find_children("*", "Label", true, false).map(func(l): return l.text)
	var warning := menu.tr("NEW_RUN_HUNTED") % HeroClasses.named("warrior").shown_name()
	assert_array(texts).contains([warning])


func test_the_screen_leaves_with_the_square_and_the_result_stays() -> void:
	await _enter()
	_world.simulation.actor(Outcome.HERO).health.apply_damage(100000)
	_world.step()
	_game._on_restart_requested()
	await _runner.simulate_frames(2)

	_game.start(1)
	await _runner.simulate_frames(2)

	assert_bool((_game.get_node("FateScreen") as FateScreen).visible).is_false()
	assert_dict(_saved().death.fate).is_not_empty()


func test_the_test_scene_shows_the_screen() -> void:
	var scene: Node = auto_free((load("res://tests/scenes/dice.tscn") as PackedScene).instantiate())
	_runner = scene_runner(scene)
	await _runner.simulate_frames(2)

	assert_bool((scene.get_node("FateScreen") as FateScreen).visible).is_true()
