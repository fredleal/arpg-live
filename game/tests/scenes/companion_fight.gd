extends "res://features/trial/trial_game.gd"
## The companion prototype in the middle of a fight, for a picture of it: the robot of the
## prototype has played a few seconds with the lightning robot. It opens paused: tap to go on.

const PLAYED_TICKS := 360


func _ready() -> void:
	super()
	_play("robot", ElementState.Element.WATER)
	var world: World = _run.get_node("World")
	var robot := TrialRobot.new(world.simulation.seed_value)
	for tick in PLAYED_TICKS:
		for command: SimCommand in robot.commands(world.simulation):
			world.send(command)
		world.step()
	world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if _run != null and AnyPress.is_new(event):
		(_run.get_node("World") as World).paused = false
