class_name World
extends Node
## The only bridge between the scene and the `Simulation`: one tick per physics frame.

## The events of one tick. Emitted once per tick, also when nothing happened.
signal ticked(events: Array[SimEvent])

## Has no walkable area until `start` gives it one.
var simulation := Simulation.new(0, Rect2())

var _commands: Array[SimCommand] = []


func _physics_process(_delta: float) -> void:
	step()


## Begins a new run, without actors. `bounds` is the walkable area of the room.
func start(bounds: Rect2, seed_value: int = 0) -> void:
	simulation = Simulation.new(seed_value, bounds)
	_commands = []


## The command takes effect on the next tick.
func send(command: SimCommand) -> void:
	_commands.append(command)


## Advances the simulation by one tick. Tests call it directly to run without waiting.
func step() -> void:
	var commands := _commands
	_commands = []
	simulation.step(commands)
	ticked.emit(simulation.events)
