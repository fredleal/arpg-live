extends "res://tests/scenes/menu.gd"
## The options with the larger text.


func _ready() -> void:
	super()
	TextSize.apply(get_tree(), true)


func _exit_tree() -> void:
	TextSize.apply(get_tree(), false)
