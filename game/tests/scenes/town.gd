extends "res://features/town/town_game.gd"
## The square of the town: walk to a villager to talk, or through the door of the church.


func _ready() -> void:
	super()
	_go_to_town()


## Also back here after a run, as in the published game.
func _on_restart_requested() -> void:
	_go_to_town()
