extends GdUnitTestSuite
## The page "About" of the options.

const PATH := "user://about_test.json"


func after_test() -> void:
	get_tree().paused = false


func test_options_open_the_page_and_back_returns_to_them() -> void:
	var menu := _menu()
	menu.show_screen(GameMenu.Screen.OPTIONS)

	(menu.find_child("About", true, false) as Button).pressed.emit()

	assert_int(menu.screen).is_equal(GameMenu.Screen.ABOUT)
	menu.back()
	assert_int(menu.screen).is_equal(GameMenu.Screen.OPTIONS)
	assert_str(str(get_viewport().gui_get_focus_owner().name)).is_equal("About")


func test_it_says_the_version_and_every_license_of_the_engine() -> void:
	var menu := _menu()

	menu.show_screen(GameMenu.Screen.ABOUT)

	var said := PackedStringArray()
	for label: Label in menu.find_children("*", "Label", true, false):
		said.append(label.text)
	var all := "\n".join(said)
	assert_str(all).contains(BuildVersion.commit())
	assert_str(all).contains(Engine.get_license_text())
	for component: Dictionary in Engine.get_copyright_info():
		assert_str(all).contains(str(component["name"]))
	var licenses := Engine.get_license_info()
	for license: String in licenses:
		assert_str(all).contains(str(licenses[license]).strip_edges())


func test_its_buttons_open_the_repository_and_the_issues() -> void:
	var menu := _menu()
	menu.show_screen(GameMenu.Screen.ABOUT)
	var page: AboutPage = menu.find_child("Page", true, false)
	var opened: Array[String] = []
	page.open = func(address: String) -> void: opened.append(address)

	(page.find_child("Repository", true, false) as Button).pressed.emit()
	(page.find_child("Report", true, false) as Button).pressed.emit()

	(
		assert_array(opened)
		. contains_exactly(
			[
				"https://github.com/fredleal/arpg-live",
				"https://github.com/fredleal/arpg-live/issues/new",
			]
		)
	)


func test_held_keys_scroll_the_licenses_down_and_up() -> void:
	var menu := _menu()
	menu.show_screen(GameMenu.Screen.ABOUT)
	await await_idle_frame()
	await await_idle_frame()
	var list: LicenseList = menu.find_child("Licenses", true, false)
	list.grab_focus()

	Input.action_press("ui_down")
	await _wait(0.2)
	Input.action_release("ui_down")
	var below := list.scroll_vertical
	Input.action_press("ui_up")
	await _wait(0.6)
	Input.action_release("ui_up")

	assert_int(below).is_greater(0)
	assert_int(list.scroll_vertical).is_equal(0)


func test_focus_leaves_the_licenses_only_at_an_end() -> void:
	var menu := _menu()
	menu.show_screen(GameMenu.Screen.ABOUT)
	await await_idle_frame()
	await await_idle_frame()
	var list: LicenseList = menu.find_child("Licenses", true, false)

	assert_bool(list.draw_focus_border).is_true()
	assert_bool(list.keeps(-1.0)).is_false()
	assert_bool(list.keeps(1.0)).is_true()


## The menu pauses the tree, which also stops the timer of `await_millis`.
func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _menu() -> GameMenu:
	var menu: GameMenu = auto_free(preload("res://features/menu/game_menu.tscn").instantiate())
	menu.options_path = PATH
	add_child(menu)
	return menu
