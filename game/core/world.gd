class_name World
extends Node
## The only bridge between the scene and the `Simulation`: one tick per physics frame, unless
## `speed` or `paused` say otherwise.

## The events of one tick. Emitted once per tick, also when nothing happened.
signal ticked(events: Array[SimEvent])
## How long the simulation took for one tick. It is only measured while something is connected.
signal tick_timed(usec: int)

## Has no walkable area until `start` gives it one.
var simulation := Simulation.new(0, Rect2())
## Ticks per physics frame. Below 1, some frames have none. The simulation only sees whole ticks.
var speed := 1.0
## Stops the physics frames from advancing the run. `step` still does.
var paused := false
## Whether the runs that `start` begins obey developer commands. `DeveloperTools` turns it on.
var allows_developer := false

var _commands: Array[SimCommand] = []
## Empty while the game is not being recorded.
var _record: Dictionary = {}
## The recording being played, or null in a live game.
var _playback: RunData
var _playback_ticks := 0
## The part of a tick that the frames so far have not reached.
var _due := 0.0


func _physics_process(_delta: float) -> void:
	if paused:
		return
	_due += speed
	while _due >= 1.0:
		_due -= 1.0
		step()


## Begins a new run, without actors. `bounds` is the walkable area of the room.
func start(bounds: Rect2, seed_value: int = 0) -> void:
	simulation = Simulation.new(seed_value, bounds, allows_developer)
	_commands = []
	_record = {}
	_playback = null
	_due = 0.0


## The command takes effect on the next tick. A playback ignores it.
func send(command: SimCommand) -> void:
	if _playback == null:
		_commands.append(command)


## Records the run from here on. Call it once the actors are added and before the first tick:
## later, or during a playback, it returns false.
func record() -> bool:
	if simulation.tick_count > 0 or _playback != null:
		return false
	_record = Recording.of_start(simulation)
	return true


## The run recorded so far, or an empty dictionary.
func recording() -> Dictionary:
	if _record.is_empty():
		return {}
	var data := _record.duplicate(true)
	data["ticks"] = simulation.tick_count
	return data


## Replaces the run with a recorded one, which then advances with each tick and stops
## where the recording ends. Returns the problems of `data`: with any, nothing changes.
func play(data: Dictionary) -> PackedStringArray:
	var check := DataCheck.new()
	var run := Recording.read(data, check)
	if check.errors.is_empty():
		start(Rect2())
		simulation = run.simulation
		_playback = run
		_playback_ticks = data["ticks"]
	return check.errors


## Advances the simulation by one tick. Tests call it directly to run without waiting.
func step() -> void:
	if _playback != null and simulation.tick_count >= _playback_ticks:
		return
	var timed := tick_timed.has_connections()
	var start_usec := Time.get_ticks_usec() if timed else 0
	if _playback == null:
		_step_live()
	else:
		_playback.advance()
	if timed:
		tick_timed.emit(Time.get_ticks_usec() - start_usec)
	ticked.emit(simulation.events)


func _step_live() -> void:
	var commands := _commands
	_commands = []
	if not _record.is_empty():
		for command in commands:
			Recording.add_command(_record, simulation.tick_count + 1, command)
	simulation.step(commands)
