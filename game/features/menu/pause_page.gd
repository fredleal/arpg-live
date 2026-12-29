class_name PausePage
## The rows of the pause screen.


static func fill(menu: GameMenu, rows: MenuRows) -> void:
	rows.add_text("PAUSED", 56)
	rows.add_button("Resume", "RESUME", menu.show_screen.bind(GameMenu.Screen.NONE))
	rows.add_button("Options", "OPTIONS", menu.open_options)
	if not menu.running_class.is_empty():
		rows.add_button("Town", "TO_TOWN", _ask_to_leave.bind(menu, rows))
	rows.add_button("Title", "TO_TITLE", menu.show_screen.bind(GameMenu.Screen.TITLE))
	var game := menu.get_parent()
	var turn := game.get_node_or_null("TurnGuard") as TurnGuard
	if turn:
		turn.add_tip(rows)
	var layout := game.get_node_or_null("ScreenLayout")
	if layout != null:
		PauseExtras.fill(game, menu, rows)


## Leaving ends the run, so it is asked once.
static func _ask_to_leave(menu: GameMenu, rows: MenuRows) -> void:
	rows.clear()
	rows.add_text("LEAVE_ENDS_RUN")
	var keeper: RunKeeper = menu.get_parent().get_node_or_null("RunKeeper")
	if keeper != null and keeper.is_hunted(menu.running_class):
		var warning := rows.add_text("LEAVE_HUNTED", 32)
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_button("Stay", "STAY", menu.show_screen.bind(GameMenu.Screen.PAUSE)).grab_focus()
	rows.add_button("Leave", "LEAVE_RUN", menu.play.bind(menu.town_chosen.emit))
