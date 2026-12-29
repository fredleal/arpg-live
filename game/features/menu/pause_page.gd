class_name PausePage
## The rows of the pause screen.


static func fill(menu: GameMenu, rows: MenuRows) -> void:
	rows.add_text("PAUSED", 56)
	rows.add_button("Resume", "RESUME", menu.show_screen.bind(GameMenu.Screen.NONE))
	rows.add_button("Options", "OPTIONS", menu.open_options)
	if not menu.running_class.is_empty():
		rows.add_button("Town", "TO_TOWN", menu.play.bind(menu.town_chosen.emit))
	rows.add_button("Title", "TO_TITLE", menu.show_screen.bind(GameMenu.Screen.TITLE))
	var game := menu.get_parent()
	var turn := game.get_node_or_null("TurnGuard") as TurnGuard
	if turn:
		turn.add_tip(rows)
	var layout := game.get_node_or_null("ScreenLayout")
	if layout != null:
		PauseExtras.fill(game, menu, rows)
