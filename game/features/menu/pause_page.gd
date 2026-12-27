class_name PausePage
## The rows of the pause screen.


static func fill(menu: GameMenu, rows: MenuRows) -> void:
	rows.add_text("PAUSED", 56)
	rows.add_button("Resume", "RESUME", menu.show_screen.bind(GameMenu.Screen.NONE))
	rows.add_button("Options", "OPTIONS", menu.open_options)
	rows.add_button("Title", "TO_TITLE", menu.show_screen.bind(GameMenu.Screen.TITLE))
