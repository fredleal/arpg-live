extends GdUnitTestSuite
## What the computer layout says while the list of worn items and the old readouts are away, and
## what it has to leave as it was.

const GAME: PackedScene = preload("res://features/dungeon/dungeon_game.tscn")
const SAVE := "user://screen_news_test.json"


func before_test() -> void:
	DirAccess.remove_absolute(SAVE)


func test_low_health_darkens_the_edge_of_the_screen() -> void:
	var game := await _game()
	var edge: LowHealthEdge = game.get_node("ScreenLayout/Edge")
	var health: Health = (game.get_node("HeroOrders") as HeroOrders).hero().health

	health.apply_damage(health.maximum / 2)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(edge.low).is_false()

	health.apply_damage(health.maximum * 3 / 10)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(edge.low).is_true()


func test_a_line_says_what_was_picked_up() -> void:
	var game := await _game()
	var world: World = game.get_node("World")
	var hero := (game.get_node("HeroOrders") as HeroOrders).hero()
	var coat: Item = load("res://features/loot/padded_coat.tres")

	Loot.lay(world.simulation, coat, hero.position)
	world.step()

	var line: Label = game.get_node("ScreenLayout/PickupLine/Line")
	assert_bool(line.visible).is_true()
	assert_str(line.text).contains(tr(coat.title))
	var pause: Control = game.get_node("Menu/Pause")
	assert_bool(line.get_global_rect().intersects(pause.get_global_rect())).is_false()


func test_pressing_screen_in_the_options_changes_and_keeps_it() -> void:
	var game := await _game()
	var menu: GameMenu = game.get_node("Menu")
	menu.open_options()

	(menu.find_child("Screen", true, false) as Button).pressed.emit()

	assert_str(GameOptions.load_from(SAVE).screen).is_equal("computer")
	assert_str((menu.find_child("Screen", true, false) as Button).text).is_equal("SCREEN_COMPUTER")
	menu.show_screen(GameMenu.Screen.NONE)
	ScreenLayout.choice = ""


func test_a_scene_without_a_menu_keeps_hidden_what_it_hid() -> void:
	var game := await _game()
	game.get_node("Menu").free()
	var shake: Control = game.get_node("Hud/Shake")
	shake.visible = false

	await _frames()

	assert_bool(shake.visible).is_false()


func test_the_pause_in_the_square_shows_no_seed() -> void:
	var game := await _game()
	game._go_to_town()
	await _frames()

	(game.get_node("Menu") as GameMenu).open_pause()

	assert_object(game.get_node("Menu").find_child("SeedLine", true, false)).is_null()


func test_the_potion_button_is_as_before_after_a_touch() -> void:
	var game := await _game()
	var potion: PotionButton = game.get_node("PotionButton")
	var drink: Button = game.get_node("PotionButton/Drink")

	game.get_viewport().push_input(InputEventScreenTouch.new())
	await _frames()

	for state: String in ["normal", "hover", "pressed"]:
		assert_bool(drink.has_theme_stylebox_override(state)).is_false()
	assert_bool(drink.has_theme_constant_override("line_spacing")).is_false()
	assert_int(drink.get_theme_font_size("font_size")).is_equal(24)
	assert_bool(potion.slot).is_false()


func _game() -> Node:
	var game := GAME.instantiate()
	game.shows_title = false
	game.save_path = SAVE
	add_child(auto_free(game))
	await _frames()
	return game


func _frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
