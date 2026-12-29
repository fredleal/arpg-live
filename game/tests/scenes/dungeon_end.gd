extends "res://features/dungeon/dungeon_game.gd"
## The game after a whole run that a robot won, to show the end summary with a new best time.

## A run that the careful robot wins.
const SEED := 28
## Three minutes for each floor. It stops a run that no longer ends.
const MAX_TICKS := 32400
## A file of its own, emptied on each visit.
const TIMES := "user://dungeon_end.json"


func _ready() -> void:
	super()
	DirAccess.remove_absolute(TIMES)
	_times_path = TIMES
	start(SEED)
	var floor_run: Simulation = null
	var robot: CarefulRobot
	for tick in MAX_TICKS:
		_descend()
		if _world.paused:
			break
		# Each floor gets a new one: it remembers places of its floor.
		if _world.simulation != floor_run:
			floor_run = _world.simulation
			robot = CarefulRobot.new(DungeonPlay.HABITS)
		for command in robot.commands(floor_run):
			_world.send(command)
		_world.step()
