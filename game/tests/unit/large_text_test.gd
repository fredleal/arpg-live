extends GdUnitTestSuite
## The larger text of the options: it is kept, it enlarges the text, and nothing is cut on wide and
## upright screens.

const GAME: PackedScene = preload("res://features/dungeon/dungeon_game.tscn")
## In units of the game: a wide screen, an upright one, a tall phone, a 4:3 tablet, a 5:4 monitor
## and a square window.
const SCREENS: Array[Vector2] = [
	Vector2(1280, 720),
	Vector2(720, 1280),
	Vector2(720, 1558),
	Vector2(960, 720),
	Vector2(900, 720),
	Vector2(720, 720),
]


func after_test() -> void:
	get_tree().paused = false
	TextSize.apply(get_tree(), false)
	TranslationServer.set_locale("en")


func test_the_choice_is_kept_and_enlarges_the_text() -> void:
	var path := create_temp_dir("large_text").path_join("player.json")
	var options := GameOptions.new()
	options.large_text = true
	options.keep(path)
	var before := _label(20)

	GameOptions.load_from(path).apply("")
	var after := _label(20)
	var title := _label(72)

	assert_int(before.get_theme_font_size("font_size")).is_equal(25)
	assert_int(after.get_theme_font_size("font_size")).is_equal(25)
	assert_int(title.get_theme_font_size("font_size")).is_equal(72)
	GameOptions.new().apply("")
	assert_int(after.get_theme_font_size("font_size")).is_equal(20)


func test_the_comparison_of_an_item_grows_too() -> void:
	var text: RichTextLabel = auto_free(RichTextLabel.new())
	text.add_theme_font_size_override("normal_font_size", 20)
	add_child(text)

	TextSize.apply(get_tree(), true)
	assert_int(text.get_theme_font_size("normal_font_size")).is_equal(25)
	TextSize.apply(get_tree(), false)
	assert_int(text.get_theme_font_size("normal_font_size")).is_equal(20)


func test_nothing_of_the_menu_or_the_end_is_cut_with_larger_text() -> void:
	await _assert_nothing_cut(true)


func test_nothing_of_the_menu_or_the_end_is_cut_with_normal_text() -> void:
	await _assert_nothing_cut(false)


func _assert_nothing_cut(large: bool) -> void:
	for language: String in ["en", "pt"]:
		TranslationServer.set_locale(language)
		for screen: Vector2 in SCREENS:
			var game := await _game_on(screen, large)
			var menu: GameMenu = game.get_node("Menu")
			# The licenses take long to lay out, and this is the widest and highest case of their page.
			var about := [GameMenu.Screen.ABOUT] if large and language == "pt" else []
			for shown: GameMenu.Screen in [1, 2, 3, 4] + about:
				menu.show_screen(shown)
				await _assert_inside(menu, screen)
			await _assert_choice_inside(menu, screen)
			menu.show_screen(GameMenu.Screen.NONE)
			# Or the game, whose run goes on, would hide the summary at its next frame.
			game.set_process(false)
			var summary: RunSummary = game.find_child("Summary", true, false)
			var tally := RunTally.new(1)
			tally.killer = "gravemaw"
			tally.defeated = {"enemy": 12, "archer": 5, "brute": 3, "charger": 2, "healer": 2}
			var items := "Padded coat · Common, Swift charm · Magic, Rusty sword · Rare"
			summary.news = [tr("YOU_KEEP") % items, tr("SKILLS_OPENED")]
			summary.present(tally, false, 2000000000, 123456, false)
			assert_bool(summary.is_visible_in_tree()).is_true()
			await _assert_inside(summary, screen)


## With the extra line of a new dungeon, which makes the choice of class highest.
func _assert_choice_inside(menu: GameMenu, screen: Vector2) -> void:
	menu.show_screen(GameMenu.Screen.CHOICE)
	await _assert_inside(menu, screen)
	(menu.find_child("NewDungeon", true, false) as Button).pressed.emit()
	await _assert_inside(menu, screen)


func _label(size: int) -> Label:
	var label: Label = auto_free(Label.new())
	label.add_theme_font_size_override("font_size", size)
	add_child(label)
	return label


func _assert_inside(parent: Node, screen: Vector2) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	for each: Control in parent.find_children("*", "Control", true, false):
		# The licenses scroll: the list has to fit, not what it holds.
		if each.find_parent("Licenses"):
			continue
		var shows := each is Button or each is Label or each is LicenseList
		if shows and each.is_visible_in_tree():
			(
				assert_bool(Rect2(Vector2.ZERO, screen).encloses(each.get_global_rect()))
				. override_failure_message(
					"%s is cut at %s: %s" % [each.name, screen, each.get_global_rect()]
				)
				. is_true()
			)


func _game_on(screen: Vector2, large: bool) -> Node:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(screen)
	add_child(viewport)
	var game := GAME.instantiate()
	game.shows_title = false
	game.save_path = create_temp_dir("large_text").path_join("none.json")
	viewport.add_child(game)
	await get_tree().process_frame
	TextSize.apply(get_tree(), large)
	return game
