extends "res://tests/scenes/town.gd"
## The square after the first death: the demon says why the hero is back. Walk to a villager for
## what they say then.


func _ready() -> void:
	super()
	_town.tell(StoryMemory.DEATH, true)
