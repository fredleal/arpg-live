extends SceneTree
## Plays the marks test room with each style of `MarksRobot` over many seeds and prints a table:
## `godot --headless --path game -s res://features/simulate/marks_table.gd -- 40`

const LIMIT := 300 * Simulation.TICKS_PER_SECOND


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if not args.is_empty() else 40
	print("| Robot | Wins | Waves reached | Health left when it won | Seconds |")
	print("| --- | --- | --- | --- | --- |")
	for style: MarksRobot.Style in MarksRobot.Style.values():
		print(_row(style, seeds))
	quit()


func _row(style: MarksRobot.Style, seeds: int) -> String:
	var wins := 0
	var waves := 0.0
	var health := 0.0
	var seconds := 0.0
	for seed_value in range(1, seeds + 1):
		var simulation := play(style, seed_value)
		var hero := simulation.actor(Outcome.HERO)
		if Outcome.of(simulation, Outcome.HERO) == Outcome.Result.WON:
			wins += 1
			health += hero.health.current
		waves += simulation.waves.arenas[0].wave
		seconds += float(simulation.tick_count) / Simulation.TICKS_PER_SECOND
	var left := "%d" % roundi(health / wins) if wins > 0 else "-"
	var values := [MarksRobot.Style.find_key(style).to_lower(), wins, seeds]
	return (
		"| %s | %d of %d | %.1f | %s | %.0f |" % (values + [waves / seeds, left, seconds / seeds])
	)


static func play(style: MarksRobot.Style, seed_value: int) -> Simulation:
	var simulation := Simulation.new(seed_value, MarksRoom.bounds())
	MarksRoom.set_up(simulation)
	var robot := MarksRobot.new(style)
	while simulation.tick_count < LIMIT:
		if Outcome.of(simulation, Outcome.HERO) != Outcome.Result.ONGOING:
			break
		simulation.step(robot.commands(simulation))
	return simulation
