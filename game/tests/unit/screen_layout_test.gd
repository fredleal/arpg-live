extends GdUnitTestSuite
## The layout of the screen: which one shows, and where the one for mouse, keys and gamepad puts
## everything.

const GAME: PackedScene = preload("res://features/dungeon/dungeon_game.tscn")
const SAVE := "user://screen_layout_test.json"
## In units of the game, for 1280x720, 1920x1080, 844x390, 390x844 and 768x1024.
const SCREENS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1558, 720),
	Vector2i(720, 1558),
	Vector2i(720, 960),
]
const SHOWN: PackedStringArray = [
	"ScreenLayout/Health",
	"Skills/Skill1",
	"Skills/Skill2",
	"Skills/Skill3",
	"Skills/Skill4",
	"Dash/Layer/Button",
	"PotionButton/Drink",
	"Menu/Pause",
	"Minimap/Box",
	"Hud/Floor",
]
const HIDDEN: PackedStringArray = [
	"Attack/Button",
	"FightSounds/Buttons/Sound",
	"Hud/Shake",
	"Hud/Seed",
	"Hud/HeroHealth",
	"LootView/Hud/Panel",
]


func before_test() -> void:
	DirAccess.remove_absolute(SAVE)


func after_test() -> void:
	TextSize.apply(get_tree(), false)
	TranslationServer.set_locale("en")
	ScreenLayout.choice = ""


func test_the_last_input_chooses_the_layout_unless_one_is_chosen() -> void:
	assert_bool(ScreenLayout.is_computer("", HintDevice.Kind.TOUCH)).is_false()
	assert_bool(ScreenLayout.is_computer("", HintDevice.Kind.KEYS)).is_true()
	assert_bool(ScreenLayout.is_computer("", HintDevice.Kind.PAD)).is_true()
	assert_bool(ScreenLayout.is_computer("touch", HintDevice.Kind.KEYS)).is_false()
	assert_bool(ScreenLayout.is_computer("computer", HintDevice.Kind.TOUCH)).is_true()


func test_a_touch_and_a_key_change_the_layout_in_a_fight() -> void:
	var game := await _game_on(SCREENS[0])
	var attack: Control = game.get_node("Attack/Button")
	var dash: Control = game.get_node("Dash/Layer/Button")
	var computer_place := dash.position

	await _send(game, InputEventScreenTouch.new())

	assert_bool(attack.visible).is_true()
	assert_vector(dash.position).is_not_equal(computer_place)

	await _send(game, InputEventKey.new())

	assert_bool(attack.visible).is_false()
	assert_vector(dash.position).is_equal(computer_place)


func test_a_loose_stick_and_a_click_of_a_touch_change_nothing() -> void:
	var game := await _game_on(SCREENS[0])
	await _send(game, InputEventScreenTouch.new())
	var loose := InputEventJoypadMotion.new()
	loose.axis_value = 0.2
	var click := InputEventMouseButton.new()
	click.device = InputEvent.DEVICE_ID_EMULATION

	await _send(game, loose)
	await _send(game, click)

	assert_bool((game.get_node("Attack/Button") as Control).visible).is_true()


func test_a_chosen_layout_is_kept_and_not_changed_by_an_input() -> void:
	var options := GameOptions.new()
	options.screen = "touch"
	options.keep(SAVE)

	assert_str(GameOptions.load_from(SAVE).screen).is_equal("touch")
	var game := await _game_on(SCREENS[0])
	await _send(game, InputEventKey.new())

	assert_bool((game.get_node("Attack/Button") as Control).visible).is_true()


func test_a_fight_shows_only_what_it_needs_and_nothing_overlaps() -> void:
	for large: bool in [false, true]:
		for language: String in ["en", "pt"]:
			for units: Vector2i in SCREENS:
				var game := await _game_on(units, large, language)
				_check_screen(game, "%s %s large=%s" % [units, language, large])


func test_the_square_has_no_health_potion_or_map() -> void:
	var game := await _game_on(SCREENS[0])

	game._go_to_town()
	await get_tree().process_frame
	await get_tree().process_frame

	for path: String in ["ScreenLayout/Health", "PotionButton/Drink", "Minimap/Box", "Hud/Floor"]:
		var control: Control = game.get_node(path)
		assert_bool(_on_screen(control, SCREENS[0])).override_failure_message(path).is_false()


func test_the_buttons_of_the_square_and_the_gold_keep_apart() -> void:
	for units: Vector2i in SCREENS:
		var game := await _game_on(units)
		var talk: Control = game.get_node("Town/Talk/Button")
		var buy: Control = game.get_node("Town/Talk/Buy")
		var gold: Control = game.get_node("GoldView/Hud/Held")
		var floor_name: Control = game.get_node("Hud/Floor")

		var message := "%s %s %s" % [units, talk.get_global_rect(), buy.get_global_rect()]
		var apart := not talk.get_global_rect().intersects(buy.get_global_rect())
		assert_bool(apart).override_failure_message(message).is_true()
		assert_float(gold.get_global_rect().end.x).is_greater(
			floor_name.get_global_rect().position.x
		)
		assert_bool(gold.get_global_rect().intersects(floor_name.get_global_rect())).is_false()


func test_the_pause_has_what_left_the_screen_of_the_fight() -> void:
	var game := await _game_on(SCREENS[0])
	var menu: GameMenu = game.get_node("Menu")

	menu.open_pause()

	for button: String in ["Sound", "Shake"]:
		assert_object(menu.find_child(button, true, false)).is_not_null()
	var seed_line: Label = menu.find_child("SeedLine", true, false)
	assert_str(seed_line.text).contains(str(game.get_node("World").simulation.seed_value))
	assert_object(menu.find_child("WornWeapon", true, false)).is_not_null()


func _check_screen(game: Node, where: String) -> void:
	var units := Vector2((game.get_viewport() as SubViewport).size)
	for path: String in HIDDEN:
		var hidden: Control = game.get_node(path)
		assert_bool(hidden.is_visible_in_tree()).override_failure_message(path).is_false()
	for first in SHOWN.size():
		var one: Control = game.get_node(SHOWN[first])
		var rect := one.get_global_rect()
		var message := "%s at %s: %s" % [SHOWN[first], where, rect]
		assert_bool(one.is_visible_in_tree()).override_failure_message(message).is_true()
		(
			assert_bool(Rect2(Vector2.ZERO, units).encloses(rect))
			. override_failure_message(message)
			. is_true()
		)
		for other: String in SHOWN.slice(first + 1):
			var there := (game.get_node(other) as Control).get_global_rect()
			(
				assert_bool(rect.intersects(there))
				. override_failure_message("%s on %s" % [message, other])
				. is_false()
			)


func _on_screen(control: Control, units: Vector2i) -> bool:
	var screen := Rect2(Vector2.ZERO, units)
	return control.is_visible_in_tree() and screen.intersects(control.get_global_rect())


func _send(game: Node, event: InputEvent) -> void:
	game.get_viewport().push_input(event)
	await get_tree().process_frame
	await get_tree().process_frame


func _game_on(units: Vector2i, large := false, language := "") -> Node:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = units
	add_child(viewport)
	if large or not language.is_empty():
		var options := GameOptions.new()
		options.large_text = large
		options.language = language
		options.keep(SAVE)
	var game := GAME.instantiate()
	game.shows_title = false
	game.save_path = SAVE
	viewport.add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	return game
