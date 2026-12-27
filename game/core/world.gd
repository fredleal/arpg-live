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
## Set by a scene that draws whatever actors a run has: `open` then takes a run of another size.
var opens_any_run := false
## What happened lately in this run. Every new run empties it.
var history := RunLog.new()

var _commands: Array[SimCommand] = []
## Empty while the game is not being recorded.
var _record: Dictionary = {}
## The recording being played, or null in a live game.
var _playback: RunData
var _playback_ticks := 0
## Steps asked of a playback after its recording ended.
var _ticks_past_end := 0
## The part of a tick that the frames so far have not reached.
var _due := 0.0
## Seconds for which the physics frames still do not advance the run (`hold`).
var _held := 0.0


func _physics_process(delta: float) -> void:
	if paused:
		return
	if _held > 0.0:
		_held -= delta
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
	_ticks_past_end = 0
	_due = 0.0
	_held = 0.0
	history.clear()


## The run waits this long, in seconds, and then goes on by itself. `paused` is not touched.
func hold(seconds: float) -> void:
	_held = maxf(_held, seconds)


func is_held() -> bool:
	return _held > 0.0


## Goes on with a run that was begun before (`Snapshot`).
func resume(left: Simulation) -> void:
	start(Rect2())
	simulation = left
	history.tick = left.tick_count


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


## Shows the last tick of a recording, paused. The game goes on from there, and is still recorded.
## Returns the problems of `data`: with any, nothing changes. The scene has to set up as many
## actors as the recording, because it draws them by id, unless it sets `opens_any_run`.
func open(data: Dictionary) -> PackedStringArray:
	var check := DataCheck.new()
	var run := Recording.read(data, check)
	var drawn := simulation.actors().filter(
		func(each: SimActor) -> bool: return not each.added and each.first_tick == 0
	)
	var count := run.simulation.actors().size()
	var fits := drawn.is_empty() or count == drawn.size() or (opens_any_run and count > 0)
	if check.errors.is_empty() and not fits:
		var message := "it starts with %d actors and this scene has %d: open it where it was copied"
		check.fail("scene", message % [count, drawn.size()])
	if check.errors.is_empty():
		for tick in int(data["ticks"]):
			run.advance()
		start(Rect2())
		simulation = run.simulation
		history.tick = simulation.tick_count
		_record = data.duplicate(true)
		_record.erase("ticks")
		# A packed list cannot grow.
		_record["commands"] = RunData.command_list(_record, check)
		paused = true
	return check.errors


## The ticks of the run, plus those that went by after a recording ended: what is only drawn,
## such as a body that falls, goes on by it.
func clock() -> int:
	return simulation.tick_count + _ticks_past_end


## Advances the simulation by one tick. Tests call it directly to run without waiting.
func step() -> void:
	if _playback != null and simulation.tick_count >= _playback_ticks:
		_ticks_past_end += 1
		return
	history.tick = simulation.tick_count + 1
	var timed := tick_timed.has_connections()
	var start_usec := Time.get_ticks_usec() if timed else 0
	if _playback == null:
		_step_live()
	else:
		_playback.advance()
	if timed:
		tick_timed.emit(Time.get_ticks_usec() - start_usec)
	history.add_tick(simulation.tick_count, simulation.events, simulation.ignored)
	ticked.emit(simulation.events)


func _step_live() -> void:
	# A build with the developer panel can copy the situation at any moment.
	if allows_developer and _record.is_empty():
		record()
	var commands := _commands
	_commands = []
	var before := simulation.tick_count
	simulation.step(commands)
	# While a power-up is chosen no tick goes by, and all that was asked has been ignored.
	if not _record.is_empty() and simulation.tick_count > before:
		for command in commands:
			Recording.add_command(_record, simulation.tick_count, command)
