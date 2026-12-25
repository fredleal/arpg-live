extends "res://features/dungeon/dungeon_game.gd"
## The game after a whole dungeon that a robot won, to show the end message.

## A dungeon that the robot wins.
const SEED := 31
## Three minutes. It stops a run that no longer ends.
const MAX_TICKS := 10800


func _ready() -> void:
	super()
	start(SEED)
	for tick in MAX_TICKS:
		if _world.paused:
			break
		for command in DungeonRobot.commands(_world.simulation):
			_world.send(command)
		_world.step()
