extends "res://features/town/town_game.gd"
## The square of the town: walk to a villager to talk, or through the door of the church.


func _ready() -> void:
	super()
	_go_to_town()
