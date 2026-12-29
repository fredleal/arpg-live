class_name OptionsPage
## The rows of the options screen.


static func fill(menu: GameMenu, rows: MenuRows, options: GameOptions) -> void:
	var title := rows.add_text("OPTIONS", 56)
	rows.add_text(menu.tr("VOLUME") % options.volume)
	var grid := OptionGrid.new(options, menu.options_path, title)
	grid.changed.connect(menu.keep_options)
	rows.add_child(grid)
	var turn := menu.get_parent().get_node_or_null("TurnGuard") as TurnGuard
	if turn:
		turn.add_tip(rows)
	# Not while a run is paused: its end would write the progress again.
	var from_title := menu.options_from == GameMenu.Screen.TITLE
	var erase := _ask_erase.bind(menu, rows) if from_title else Callable()
	AboutPage.add_last_row(rows, menu.back, menu.open_about, erase)


static func _ask_erase(menu: GameMenu, rows: MenuRows) -> void:
	rows.clear()
	var question := EraseQuestion.new(menu)
	rows.add_child(question)
	(question.get_child(1) as Button).grab_focus()
