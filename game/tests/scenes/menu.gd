extends Node
## One screen of the menu of the game, with its own options file.

const PATH := "user://menu_test.json"

@export var screen := GameMenu.Screen.TITLE

@onready var _menu: GameMenu = $Menu


func _ready() -> void:
	_menu.options_path = PATH
	var query := BrowserAddress.new().query() if OS.has_feature("web") else ""
	_menu.apply_options(query)
	_menu.show_screen(screen)
