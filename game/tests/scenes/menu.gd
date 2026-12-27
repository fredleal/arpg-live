extends Node
## One screen of the menu of the game, with its own options file.

const PATH := "user://menu_test.json"

@export var screen := GameMenu.Screen.TITLE
## Used instead of what the address says, when not empty, such as for another language.
@export var address_query := ""

@onready var _menu: GameMenu = $Menu


func _ready() -> void:
	_menu.options_path = PATH
	var query := BrowserAddress.new().query() if OS.has_feature("web") else ""
	if not address_query.is_empty():
		query = address_query
	_menu.apply_options(query)
	_menu.show_screen(screen)
