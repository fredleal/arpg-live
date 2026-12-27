extends SceneTree
## Prints the table of the robot for the companion prototype. Arguments after `--`: how many runs
## for each companion, a folder for a recording of the start of the first run of each, and one
## companion to leave the others out, such as to run them side by side.
## Each weapon gets its own rows.
## godot --headless --path game -s res://features/trial/trial_table.gd -- 50 ../build/trial

## A run longer than this counts as lost.
const LIMIT := 15 * 60 * Simulation.TICKS_PER_SECOND
## Ticks of the recording: what a GIF shows at its real speed.
const SHOWN := 600


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	var runs := int(arguments[0]) if arguments.size() > 0 else 50
	var names := ["fairy", "robot", "healer"] if arguments.size() < 3 else [arguments[2]]
	print("| Weapon | Companion | Wins of %d | Won, median | All, median | Reactions |" % runs)
	print("| --- | --- | --- | --- | --- | --- |")
	for name: String in names:
		var companion: CompanionStats = load("res://features/companion/%s.tres" % name)
		for weapon: Weapon in Weapons.all():
			var of := weapon.resource_path.get_file().get_basename()
			_row([of, name], weapon, companion, runs)
			if arguments.size() > 1:
				_record(weapon, companion, "%s/%s_%s.json" % [arguments[1], of, name])
	quit()


func _row(names: Array, weapon: Weapon, companion: CompanionStats, runs: int) -> void:
	var won: Array[int] = []
	var all: Array[int] = []
	var reactions := 0
	for seed_value in range(1, runs + 1):
		var run := _play(weapon, companion, seed_value, LIMIT)
		var simulation: Simulation = run["simulation"]
		all.append(simulation.tick_count)
		reactions += run["reactions"]
		if Outcome.of(simulation, Outcome.HERO) == Outcome.Result.WON:
			won.append(simulation.tick_count)
	var row := names + [won.size(), _median(won), _median(all), reactions / float(runs)]
	print("| %s | %s | %d | %s | %s | %.0f |" % row)


## The element of the hero goes round with the seed.
func _play(weapon: Weapon, companion: CompanionStats, seed_value: int, ticks: int) -> Dictionary:
	var simulation := Simulation.new(seed_value, Trial.bounds())
	Trial.set_up(simulation, companion, _element(seed_value), weapon)
	var data := Recording.of_start(simulation)
	var robot := TrialRobot.new(seed_value)
	var reactions := 0
	while simulation.tick_count < ticks:
		if Outcome.of(simulation, Outcome.HERO) != Outcome.Result.ONGOING:
			break
		var commands := robot.commands(simulation)
		for command: SimCommand in commands:
			Recording.add_command(data, simulation.tick_count + 1, command)
		simulation.step(commands)
		reactions += TrialRun.reactions_in(simulation.events)
	data["ticks"] = simulation.tick_count
	return {"simulation": simulation, "reactions": reactions, "recording": data}


func _element(seed_value: int) -> ElementState.Element:
	return (seed_value % 3 + 1) as ElementState.Element


func _record(weapon: Weapon, companion: CompanionStats, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var run := _play(weapon, companion, 1, SHOWN)
	var simulation: Simulation = run["simulation"]
	Recording.save_file(path, run["recording"])
	var file := FileAccess.open(path.replace(".json", ".hash"), FileAccess.WRITE)
	file.store_string(StateHash.of(simulation) + "\n")


static func _median(ticks: Array[int]) -> String:
	if ticks.is_empty():
		return "-"
	ticks.sort()
	return RunText.time(ticks[ticks.size() / 2])
