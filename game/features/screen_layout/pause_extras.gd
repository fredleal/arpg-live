class_name PauseExtras
## What the pause screen holds for the computer layout, which keeps the fight clear: sound, camera
## shake, seed, version, the worn items and the developer panel.

## At most. A wide screen keeps a long item on one line.
const WIDTH := 1000.0
const SIDE := 20.0


static func fill(game: Node, menu: GameMenu, rows: MenuRows) -> void:
	var switches := HFlowContainer.new()
	switches.alignment = FlowContainer.ALIGNMENT_CENTER
	switches.custom_minimum_size.x = _width(menu)
	switches.add_theme_constant_override("h_separation", 24)
	rows.add_child(switches)
	_add_sound(switches, game, menu)
	_add_shake(switches, game)
	var seed_value: int = (game.get_node("World") as World).simulation.seed_value
	# The square has no seed of its own.
	if not (game.get_node("Town") as Town).is_open():
		var line := "%s · %s" % [menu.tr("SEED") % seed_value, BuildVersion.commit()]
		_add_line(rows, line, _width(menu)).name = "SeedLine"
	var worn := game.get_node("LootView/Hud/Panel/Worn")
	for label: Label in worn.get_children():
		var copy := _add_line(rows, label.text, _width(menu))
		copy.name = "Worn" + label.name
		copy.self_modulate = label.self_modulate
	_add_developer(switches, game, menu)
	if menu.get_viewport().get_visible_rect().size.y < OptionGrid.SHORT_SCREEN:
		_make_room(rows)


static func _width(menu: GameMenu) -> float:
	return minf(WIDTH, menu.get_viewport().get_visible_rect().size.x - 2 * SIDE)


## A short screen has no room for the title and for buttons of full height.
static func _make_room(rows: MenuRows) -> void:
	(rows.get_child(0) as Control).hide()
	for button: Button in rows.find_children("*", "Button", false, false):
		button.custom_minimum_size.y = OptionGrid.LOW_BUTTON


## A long item takes a second line instead of the sides of the screen.
static func _add_line(rows: MenuRows, text: String, width: float) -> Label:
	var label := rows.add_text(text, 18)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	return label


static func _add_sound(row: Node, game: Node, menu: GameMenu) -> void:
	var real: Button = game.get_node("FightSounds/Buttons/Sound")
	var toggle := func() -> void:
		real.pressed.emit()
		menu.show_screen(menu.screen)
	var button := MenuRows.add_to(row, "Sound", real.text, toggle)
	button.custom_minimum_size = Vector2(300, 64)


static func _add_shake(row: Node, game: Node) -> void:
	var shown: ShakeToggle = game.get_node("Hud/Shake")
	var toggle := ShakeToggle.new()
	toggle.name = "Shake"
	toggle.choice_path = shown.choice_path
	toggle.add_theme_font_size_override("font_size", 28)
	toggle.toggled.connect(shown.set_pressed_no_signal)
	row.add_child(toggle)


static func _add_developer(row: Node, game: Node, menu: GameMenu) -> void:
	for child: Node in game.get_node("World").get_children():
		if child is DeveloperPanel:
			var open := func() -> void:
				menu.show_screen(GameMenu.Screen.NONE)
				(child.get_node("Toggle") as Button).pressed.emit()
			MenuRows.add_to(row, "Dev", "Dev", open).custom_minimum_size = Vector2(120, 64)
