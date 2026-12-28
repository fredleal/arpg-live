class_name EraseQuestion
extends MenuRows
## Erases the progress of one class: asks which, and then asks again.

var _menu: GameMenu


func _init(menu: GameMenu) -> void:
	_menu = menu
	add_text("ERASE_WHICH", 40)
	for each: HeroClass in menu.classes:
		add_button(each.id(), each.shown_name(), _ask.bind(each))
	add_button("Back", "BACK", _leave)


func _ask(each: HeroClass) -> void:
	clear()
	var sure := add_text(tr("ERASE_SURE") % each.shown_name(), 32)
	sure.name = "Sure"
	sure.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_button("Keep", "ERASE_NO", _leave).grab_focus()
	add_button("Erase", "ERASE_YES", _erase.bind(each.id()))


func _erase(id: String) -> void:
	ClassSave.erase(_menu.options_path, id)
	_menu.erased.emit(id)
	_leave()


func _leave() -> void:
	_menu.show_screen(GameMenu.Screen.OPTIONS)
