extends "res://tests/scenes/dungeon_fight.gd"
## A fight that was kept as a left run is and built again from that text, paused where it was left.
## Prints an error when the text is refused. Tap to go on.


func _ready() -> void:
	super()
	var run := KeptRun.new()
	run.seed_value = _descent.seed_value
	run.tally = _tally
	run.simulation = _world.simulation
	var left := KeptRun.read(run.write())
	if not left.refusal.is_empty():
		push_error("The kept run was refused: %s" % left.refusal)
		return
	_descent = DungeonDescent.new(left.seed_value)
	_show_floor(_descent.resume(_world, left.simulation, left.floor_number, left.tally))
	_world.paused = true
