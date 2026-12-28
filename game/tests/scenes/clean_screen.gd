extends "res://features/town/town_game.gd"
## The published game in a fight, without its title, so that the screenshots show the layout that
## the screen gets (ADR 0071). Its progress goes to its own file.


func _ready() -> void:
	shows_title = false
	save_path = "user://clean_screen.json"
	address_query = "?seed=7"
	super()


func _is_published() -> bool:
	return true
