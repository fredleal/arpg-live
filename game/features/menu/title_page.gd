class_name TitlePage
## The rows of the title: the name of the game, the run that was left, if there is one, and the
## ways on.


static func fill(menu: GameMenu, rows: MenuRows) -> void:
	_add_name(rows)
	_add_notice(rows, menu.notice)
	_add_left_runs(menu, rows)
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


## A button for each class that has a run to go on with: the run behind the menu first, else the one
## of the class played last.
static func _add_left_runs(menu: GameMenu, rows: MenuRows) -> void:
	for each: HeroClass in _with_a_run(menu):
		var id := each.id()
		var key := "CONTINUE" if id == menu.running_class else "CONTINUE_RUN"
		var words := "%s: %s" % [TranslationServer.translate(key), each.shown_name()]
		var first := rows.get_node_or_null("Continue") == null
		rows.add_button("Continue" if first else "Continue_%s" % id, words, menu.go_on.bind(id))


static func _with_a_run(menu: GameMenu) -> Array[HeroClass]:
	var found: Array[HeroClass] = []
	for each: HeroClass in menu.classes:
		if each.id() == menu.running_class or menu.kept.has(each.id()):
			found.insert(0 if each.id() == menu.last_class else found.size(), each)
	for each: HeroClass in found.duplicate():
		if each.id() == menu.running_class:
			found.erase(each)
			found.push_front(each)
	return found
