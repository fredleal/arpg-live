extends "res://tests/unit/resume_run_suite.gd"
## The title and the choice of class of the published game (`ClassChoice`).

const ROGUES := "res://tests/classes/"
const CLASSES := "res://features/classes/"


func after_test() -> void:
	super()
	HeroClasses.folder = CLASSES
	TranslationServer.set_locale("en")
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_DPAD_RIGHT]:
		DeviceInput.pad(button, false)
	# The clicks leave the mouse over a button, and other tests read where it is.
	var back := InputEventMouseMotion.new()
	Input.parse_input_event(back)
	Input.flush_buffered_events()


func test_the_title_offers_play_options_and_about_over_a_moving_light() -> void:
	var game := _open()
	var menu := _menu(game)

	for name: String in ["Play", "Options", "About"]:
		assert_object(_button(game, name)).is_not_null()
	assert_object(_button(game, "Continue")).is_null()
	var backdrop: TitleBackdrop = menu.find_child("Backdrop", true, false)
	var before := backdrop.light_at()
	backdrop.advance(1.0)
	assert_vector(backdrop.light_at()).is_not_equal(before)
	_button(game, "About").pressed.emit()
	menu.back()
	assert_int(menu.screen).is_equal(GameMenu.Screen.TITLE)


func test_play_and_one_card_start_the_run_of_that_class() -> void:
	var game := _open()
	HeroClasses.folder = ROGUES
	_menu(game).classes = HeroClasses.playable()

	_button(game, "Play").pressed.emit()
	assert_int(_menu(game).screen).is_equal(GameMenu.Screen.CHOICE)
	_button(game, "rogue").pressed.emit()

	assert_int(_menu(game).screen).is_equal(GameMenu.Screen.NONE)
	assert_str(_world(game).simulation.hero_class).is_equal("rogue")
	assert_str(str(PlayerSave.load_file(_path).options.get("class"))).is_equal("rogue")


func test_the_last_class_is_already_marked() -> void:
	HeroClasses.folder = ROGUES
	PlayerSave.keep_option("class", "warrior", _path)
	var game := _open()

	_button(game, "Play").pressed.emit()

	assert_bool(_button(game, "warrior").has_focus()).is_true()
	await get_tree().process_frame


# gdlint: disable=unused-argument
func test_one_two_or_three_classes_fit_wide_and_upright(
	count: int, size: Vector2i, test_parameters := _fits()
) -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = size
	add_child(viewport)
	var classes: Array[HeroClass] = []
	for index in count:
		var each: HeroClass = HeroClasses.named("warrior").duplicate()
		classes.append(each)
	var choice := ClassChoice.new(classes, "")
	viewport.add_child(choice)
	await get_tree().process_frame
	await get_tree().process_frame

	var needed := choice.get_combined_minimum_size()

	assert_int(choice.cards().size()).is_equal(count)
	assert_float(needed.x).is_less_equal(float(size.x))
	assert_float(needed.y).is_less_equal(float(size.y))
	for card: ClassCard in choice.cards():
		var content: Control = card.get_child(0)
		var room := card.size.y - 2 * ClassCard.PADDING
		assert_float(content.get_combined_minimum_size().y).is_less_equal(room)


# gdlint: enable=unused-argument


func _fits() -> Array:
	var found := []
	for count: int in [1, 2, 3]:
		for size: Vector2i in [
			Vector2i(1280, 720), Vector2i(720, 1280), Vector2i(960, 720), Vector2i(720, 960)
		]:
			found.append([count, size])
	return found


func test_a_class_that_is_not_playable_is_not_shown() -> void:
	var hidden: HeroClass = HeroClasses.named("warrior").duplicate()
	hidden.playable = false

	assert_array(HeroClasses.only_playable([hidden])).is_empty()


func test_a_card_says_its_class_in_both_languages() -> void:
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		var card: ClassCard = auto_free(ClassCard.new(HeroClasses.named("warrior")))
		var said := card.find_children("*", "Label", true, false).map(
			func(label: Label) -> String: return label.text
		)
		var language := locale.left(2)
		assert_array(said).contains([HeroClasses.named("warrior").names[language]])
		assert_array(said).contains([HeroClasses.named("warrior").about[language]])
		assert_int(card.find_children("*", "ProgressBar", true, false).size()).is_equal(3)


# gdlint: disable=unused-argument
func test_keys_and_a_gamepad_start_in_two_presses(
	pad: bool, test_parameters := [[false], [true]]
) -> void:
	var game := _open()
	await get_tree().process_frame

	for press in 2:
		if pad:
			DeviceInput.pad(JOY_BUTTON_A, true)
			DeviceInput.pad(JOY_BUTTON_A, false)
		else:
			DeviceInput.key(KEY_ENTER, true)
			DeviceInput.key(KEY_ENTER, false)
		await get_tree().process_frame

	assert_int(_menu(game).screen).is_equal(GameMenu.Screen.NONE)


# gdlint: enable=unused-argument


# gdlint: disable=unused-argument
func test_two_touches_or_clicks_start_the_run(
	finger: bool, test_parameters := [[false], [true]]
) -> void:
	var game := _open()
	await get_tree().process_frame

	for name: String in ["Play", "warrior"]:
		await get_tree().process_frame
		var at := DeviceInput.middle_of(_button(game, name))
		for pressed: bool in [true, false]:
			if finger:
				DeviceInput.touch(at, pressed)
			else:
				DeviceInput.click(at, pressed)
		await get_tree().process_frame

	assert_int(_menu(game).screen).is_equal(GameMenu.Screen.NONE)


# gdlint: enable=unused-argument


func test_a_run_that_was_left_is_offered_first_with_its_class() -> void:
	var game := _open()
	_play(game, 30)
	_leave(game)
	await _close(game)

	var next := _open()

	var go_on := _button(next, "Continue")
	assert_str(go_on.text).contains("Warrior")
	assert_bool(go_on.has_focus()).is_true()
	assert_int(go_on.get_index()).is_less(_button(next, "Play").get_index())
	await get_tree().process_frame


func test_a_run_left_by_the_way_to_the_title_goes_on() -> void:
	var game := _open()
	_play(game, 30)
	var menu := _menu(game)
	menu.open_pause()
	_button(game, "Title").pressed.emit()

	_button(game, "Continue").pressed.emit()

	assert_int(menu.screen).is_equal(GameMenu.Screen.NONE)
	assert_int(_world(game).simulation.tick_count).is_equal(30)
	await get_tree().process_frame


func test_the_address_still_goes_straight_to_the_run() -> void:
	for query: String in ["?seed=3", "?class=warrior", "?scene=dungeon"]:
		var game := _open(query)
		assert_int(_menu(game).screen).is_equal(GameMenu.Screen.NONE)
		await _close(game)
