extends "res://features/dungeon/dungeon_game.gd"
## The game after a run that a robot lost, to show the end summary.

## A run that the robot loses.
const SEED := 1
## Three minutes for each floor. It stops a run that no longer ends.
const MAX_TICKS := 32400


func _ready() -> void:
	super()
	start(SEED)
	for tick in MAX_TICKS:
		_descend()
		if Outcome.of(_world.simulation, _hero_id) != Outcome.Result.ONGOING:
			break
		for command in DungeonRobot.commands(_world.simulation):
			_world.send(command)
		_world.step()
