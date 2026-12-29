extends GdUnitTestSuite
## What has to stay in its place when the text grows, the screen is narrow or the pause is full.

const GAME: PackedScene = preload("res://features/dungeon/dungeon_game.tscn")
const SAVE := "user://screen_fit_test.json"
const LONG := "Arma: Lâmina afiada · raro (+5 de dano, +10% de velocidade de ataque, muda o ataque)"


func before_test() -> void:
	DirAccess.remove_absolute(SAVE)


func after_test() -> void:
	TextSize.apply(get_tree(), false)
	TranslationServer.set_locale("en")
	ScreenLayout.choice = ""


func test_the_potion_slot_keeps_its_size_when_the_options_change_the_text() -> void:
	var game := await _game(Vector2i(1280, 720))
	var drink: Button = game.get_node("PotionButton/Drink")

	for large: bool in [true, false, true]:
		TextSize.apply(get_tree(), large)
		await _frames()

		assert_vector(drink.size).is_equal(Vector2(46, 46))


func test_after_a_change_of_the_text_touch_gets_the_sizes_of_the_option() -> void:
	var game := await _game(Vector2i(1280, 720))
	var drink: Button = game.get_node("PotionButton/Drink")
	var pause: Button = game.get_node("Menu/Pause")
	TextSize.apply(get_tree(), true)
	await _frames()

	game.get_viewport().push_input(InputEventScreenTouch.new())
	await _frames()

	assert_int(drink.get_theme_font_size("font_size")).is_equal(30)
	assert_int(pause.get_theme_font_size("font_size")).is_equal(45)


func test_the_talk_button_is_clear_of_the_bar_on_a_narrow_screen() -> void:
	var game := await _game(Vector2i(720, 960))
	game._go_to_town()
	await _frames()

	var talk: Control = game.get_node("Town/Talk/Button")
	for path: String in ComputerPlaces.SLOTS:
		var slot: Control = game.get_node(path)
		assert_bool(talk.get_global_rect().intersects(slot.get_global_rect())).is_false()


func test_a_full_pause_fits_a_short_screen_with_large_text() -> void:
	TranslationServer.set_locale("pt")
	for units: Vector2i in [Vector2i(1280, 720), Vector2i(960, 720), Vector2i(1558, 720)]:
		var game := await _game(units)
		var menu: GameMenu = game.get_node("Menu")
		TextSize.apply(get_tree(), true)
		menu.open_pause()
		for line: Label in game.get_node("LootView/Hud/Panel/Worn").get_children():
			line.text = LONG
		menu.show_screen(GameMenu.Screen.PAUSE)
		await _frames()

		var rows := menu.get_node("Shade/Center/Rows")
		for each: Control in rows.find_children("*", "Control", true, false):
			var inside := Rect2(Vector2.ZERO, units).encloses(each.get_global_rect())
			var message := "%s at %s: %s" % [each.name, units, each.get_global_rect()]
			assert_bool(inside).override_failure_message(message).is_true()
		menu.show_screen(GameMenu.Screen.NONE)


func _game(units: Vector2i) -> Node:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = units
	add_child(viewport)
	var game := GAME.instantiate()
	game.shows_title = false
	game.save_path = SAVE
	viewport.add_child(game)
	await _frames()
	return game


func _frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
