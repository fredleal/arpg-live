extends "res://features/dungeon/dungeon_game.gd"
## The game after a dungeon that a robot lost, to show the end summary.

## A dungeon that the robot loses.
const SEED := 1
## Three minutes. It stops a run that no longer ends.
const MAX_TICKS := 10800


func _ready() -> void:
	super()
	start(SEED)
	for tick in MAX_TICKS:
		if Outcome.of(_world.simulation, _hero_id) != Outcome.Result.ONGOING:
			break
		for command in DungeonRobot.commands(_world.simulation):
			_world.send(command)
		_world.step()
