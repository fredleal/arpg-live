extends "res://tests/unit/town_death_suite.gd"
## What the player is told before and after leaving a hunted hero.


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


func _assert_wraps(menu: GameMenu, text: String) -> void:
	var labels := menu.find_children("*", "Label", true, false)
	var found := labels.filter(func(label: Label) -> bool: return label.text == text)
	assert_int(found.size()).is_equal(1)
	if found.size() == 1:
		assert_int(found[0].autowrap_mode).is_not_equal(TextServer.AUTOWRAP_OFF)
