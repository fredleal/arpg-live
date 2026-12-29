extends GdUnitTestSuite
## The price of a death and of leaving a hunted hero, in the published game.

const GAME := "res://features/dungeon/dungeon_game.tscn"

var _path: String
var _runner: GdUnitSceneRunner
var _game: Node
var _world: World


func before_test() -> void:
	_path = create_temp_dir("town_death").path_join("player.json")
	DirAccess.remove_absolute(_path)
	DirAccess.remove_absolute(_path.get_base_dir().path_join("kept_run.json"))
	await _open()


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


func _hunt() -> void:
	_world.step()
	var enemy: SimActor = _world.simulation.actors()[1]
	enemy.prey = Outcome.HERO
	enemy.memory = SimActor.Memory.SEES


func _assert_wraps(menu: GameMenu, text: String) -> void:
	var labels := menu.find_children("*", "Label", true, false)
	var found := labels.filter(func(label: Label) -> bool: return label.text == text)
	assert_int(found.size()).is_equal(1)
	if found.size() == 1:
		assert_int(found[0].autowrap_mode).is_not_equal(TextServer.AUTOWRAP_OFF)


func _saved() -> PlayerSave:
	return PlayerSave.load_file(_path)


func _open(query := "") -> void:
	_game = auto_free((load(GAME) as PackedScene).instantiate())
	_game.save_path = _path
	_game.address_query = query
	_runner = scene_runner(_game)
	_world = _game.get_node("World")
	await _runner.simulate_frames(2)


func _choose(id: String) -> void:
	var menu: GameMenu = _game.get_node("Menu")
	menu.play(
		func() -> void:
			menu.class_chosen.emit(id)
			menu.play_chosen.emit()
	)
	await _runner.simulate_frames(2)


func _enter() -> void:
	await _choose("warrior")
	(_game.get_node("Town") as Town).entered.emit()
	await _runner.simulate_frames(2)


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


func test_the_warnings_wrap_on_an_upright_screen() -> void:
	await _enter()
	_hunt()
	var menu: GameMenu = _game.get_node("Menu")

	menu.show_screen(GameMenu.Screen.PAUSE)
	(menu.find_child("Town", true, false) as Button).pressed.emit()
	_assert_wraps(menu, "LEAVE_HUNTED")
	menu.show_screen(GameMenu.Screen.CHOICE)
	_assert_wraps(menu, menu.tr("NEW_RUN_HUNTED") % HeroClasses.named("warrior").shown_name())


func test_a_seed_link_warns_of_the_dice_and_shows_them() -> void:
	await _enter()
	_hunt()
	_game.get_node("RunKeeper").keep()
	await _open("?seed=5")
	var menu: GameMenu = _game.get_node("Menu")
	_assert_wraps(menu, "LEAVE_HUNTED")

	(menu.find_child("PlayLink", true, false) as Button).pressed.emit()
	await _runner.simulate_frames(2)

	assert_int(_saved().death.deaths).is_equal(1)
	assert_bool((_game.get_node("FateScreen") as FateScreen).visible).is_true()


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
