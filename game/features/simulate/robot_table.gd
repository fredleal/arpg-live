extends SceneTree
## Prints one row of the table of the careful or the walking robot (docs/simulate.md): wins,
## killers, length of a run, wait for a skill and damage taken. It checks no rules.
## godot --headless --path game -s res://features/simulate/robot_table.gd -- 40 mage careful 15

var _uses := UseCount.new(DungeonRobot.HERO)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var robots := ["careful", "walking"]
	if args.size() != 4 or not args[2] in robots or not (args[0] + args[3]).is_valid_int():
		printerr("Give the runs, the class, `careful` or `walking` and the reaction ticks")
		quit(1)
		return
	if HeroClasses.named(args[1]).id() != args[1]:
		printerr("The class must be the name of a class, such as mage")
		quit(1)
		return
	var habits: RobotHabits = DungeonPlay.HABITS.duplicate()
	habits.reaction_ticks = args[3].to_int()
	_print(args, _play(args[0].to_int(), args[1], args[2] == "walking", habits))
	quit()


func _play(runs: int, id: String, walks: bool, habits: RobotHabits) -> Array[Dictionary]:
	var hero_class := HeroClasses.named(id)
	var results: Array[Dictionary] = []
	for seed_value in range(1, runs + 1):
		var run := DungeonReport.start(seed_value, hero_class, true, walks)
		run.habits = habits
		run.checked = false
		run.after_step = _uses.add_tick
		results.append(run.play())
	return results


func _print(args: PackedStringArray, results: Array[Dictionary]) -> void:
	var report := DungeonReport.of(1, results)
	var ticks := 0.0
	var taken := 0.0
	for result in results:
		ticks += result["ticks"]
		taken += result["taken"]
	var seconds := ticks / Simulation.TICKS_PER_SECOND
	var wait := "-" if _uses.uses == 0 else "%.1f s" % (seconds / _uses.uses)
	var row := [args[1], args[2], args[3].to_int() / float(Simulation.TICKS_PER_SECOND)]
	row += [report["won"], report["dungeons"], report["stopped_seeds"].size()]
	row += [_killers(report["killed_by"])]
	row += [seconds / results.size(), wait, taken / results.size()]
	print("| %s | %s | %.2f s | %d of %d | %d | %s | %.0f s | %s | %.0f |" % row)


## The three kinds that killed the hero most often.
func _killers(killed_by: Dictionary) -> String:
	var kinds := killed_by.keys()
	kinds.sort_custom(func(a: String, b: String) -> bool: return killed_by[a] > killed_by[b])
	var parts := kinds.slice(0, 3).map(
		func(kind: String) -> String: return "%s %d" % [kind, killed_by[kind]]
	)
	return ", ".join(parts) if parts else "-"
