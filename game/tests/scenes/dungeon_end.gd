extends "res://features/dungeon/dungeon_game.gd"
## The game after a whole run that a robot won, to show the end summary with a new best time.

## A run that the robot wins.
const SEED := 21
## Three minutes for each floor. It stops a run that no longer ends.
const MAX_TICKS := 32400
## A file of its own, emptied on each visit.
const TIMES := "user://dungeon_end.json"


func _ready() -> void:
	super()
	DirAccess.remove_absolute(TIMES)
	_times_path = TIMES
	start(SEED)
	for tick in MAX_TICKS:
		_descend()
		if _world.paused:
			break
		for command in DungeonRobot.commands(_world.simulation):
			_world.send(command)
		_world.step()
