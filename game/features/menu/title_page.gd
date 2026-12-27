class_name TitlePage
## The rows of the title: the name of the game, the run that was left, if there is one, and the
## ways on.


static func fill(menu: GameMenu, rows: MenuRows) -> void:
	_add_name(rows)
	_add_notice(rows, menu.notice)
	_add_left_run(menu, rows)
	rows.add_button("Play", "PLAY", menu.show_screen.bind(GameMenu.Screen.CHOICE))
	rows.add_button("Options", "OPTIONS", menu.open_options)
	rows.add_button("About", "ABOUT", menu.open_about)


static func _add_name(rows: MenuRows) -> void:
	var title := rows.add_text("ARPG Live", 88)
	title.add_theme_color_override("font_color", Color(0.93, 0.85, 0.66))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title.add_theme_constant_override("outline_size", 12)


static func _add_notice(rows: MenuRows, notice: String) -> void:
	if notice.is_empty():
		return
	var said := rows.add_text(notice, 28)
	said.name = "Notice"
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## A kept run of an earlier visit, or else the run that was left for the title.
static func _add_left_run(menu: GameMenu, rows: MenuRows) -> void:
	var id := menu.kept_class if menu.offers_kept_run else menu.running_class
	if not menu.offers_kept_run and id.is_empty():
		return
	var words := TranslationServer.translate("CONTINUE_RUN" if menu.offers_kept_run else "CONTINUE")
	if not id.is_empty():
		var language := "pt" if TranslationServer.get_locale().begins_with("pt") else "en"
		words = "%s: %s" % [words, HeroClasses.named(id).names.get(language, id)]
	rows.add_button("Continue", words, menu.go_on)
