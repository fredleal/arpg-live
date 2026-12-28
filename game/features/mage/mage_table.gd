extends SceneTree
## Prints the table of the robot of the mage in rooms with crowds (`MageArena`).
## godot --headless --path game -s res://features/mage/mage_table.gd -- 20


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	var runs := int(arguments[0]) if arguments.size() > 0 else 20
	var sums := {"cleared": 0, "ticks": 0, "health": 0, "areas": 0.0, "still": 0.0}
	var parts := {}
	for seed_value in range(1, runs + 1):
		var simulation := MageArena.make(seed_value, HeroClasses.named("mage"))
		var run := MageArena.play(simulation, MageRobot.new(DungeonPlay.HABITS).commands)
		var hero := simulation.actor(Outcome.HERO)
		sums["cleared"] += int(run["left"] == 0)
		sums["ticks"] += simulation.tick_count
		sums["health"] += 100 * hero.health.current / hero.health.maximum
		sums["areas"] += run["areas"].average()
		sums["still"] += run["still"]
		for each: String in run["areas"].hits:
			var sum: Vector2i = parts.get(each, Vector2i.ZERO)
			parts[each] = sum + Vector2i(run["areas"].hits[each], run["areas"].reached[each])
	_print(runs, sums, parts)
	quit()


func _print(runs: int, sums: Dictionary, parts: Dictionary) -> void:
	var title := "| Cleared of %d | Seconds | Health left | Enemies per area hit | Standing still |"
	print(title % runs)
	print("| --- | --- | --- | --- | --- |")
	var seconds: float = sums["ticks"] / float(runs * Simulation.TICKS_PER_SECOND)
	var row := [sums["cleared"], seconds, sums["health"] / float(runs)]
	row += [sums["areas"] / runs, sums["still"] / runs]
	print("| %d | %.1f | %.0f%% | %.1f | %.0f%% |" % row)
	print("\nBy what hit: hits, enemies per hit")
	for name: String in parts:
		print("- %s: %d, %.1f" % [name, parts[name].x, parts[name].y / float(parts[name].x)])
