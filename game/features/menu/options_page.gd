class_name OptionsPage
## The rows of the options screen.


static func fill(menu: GameMenu, rows: MenuRows, options: GameOptions) -> void:
	rows.add_text("OPTIONS", 56)
	rows.add_text(menu.tr("VOLUME") % options.volume)
	var grid := OptionGrid.new(options, menu.options_path)
	grid.changed.connect(menu.keep_options)
	rows.add_child(grid)
	AboutPage.add_last_row(rows, menu.back, menu.open_about)
