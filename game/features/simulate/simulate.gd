extends SceneTree
## The `task simulate` command (docs/simulate.md): runs the robot fights, prints the report, saves
## it and any failing recording, and exits with 1 when a rule broke.
## Arguments after `--`: the first seed, the number of fights and the output folder.


func _initialize() -> void:
	# A script error below leaves this exit code.
	quit(1)
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or not args[0].is_valid_int() or not args[1].is_valid_int():
		printerr("SEED and RUNS must be whole numbers")
	elif _simulate(args[0].to_int(), args[1].to_int(), args[2]):
		quit(0)


func _simulate(first_seed: int, runs: int, folder: String) -> bool:
	DirAccess.make_dir_recursive_absolute(folder)
	var report := SimulateReport.run(first_seed, runs)
	var failure: Dictionary = report["failure"]
	if not failure.is_empty():
		var path := folder.path_join("failure-seed-%d.json" % failure["seed"])
		Recording.save_file(path, failure["recording"])
		failure["recording"] = path.get_file()
	# A recording is a JSON object too, so it saves the report.
	var saved := Recording.save_file(folder.path_join("report.json"), report)
	_print(report)
	return saved == OK and runs > 0 and report["failure"].is_empty()


func _print(report: Dictionary) -> void:
	var keys := ["seed", "runs", "fights", "fights_with_walls", "fights_with_kind", "ticks"]
	for key: String in keys + ["state_hash"]:
		print("%-32s %s" % [key, report[key]])
	_print_counts(report["counts"])
	var failure: Dictionary = report["failure"]
	if failure.is_empty():
		print("No rule broke")
		return
	var values := [failure["seed"], failure["tick"], failure["actor"], failure["rule"]]
	printerr("BROKEN RULE: seed %d, tick %d, actor %d: %s" % values)
	printerr("Recording: %s" % failure["recording"])


func _print_counts(counts: Dictionary) -> void:
	for key: String in counts:
		if key != "commands_ignored":
			print("%-32s %s" % [key, counts[key]])
	var ignored: Dictionary = counts["commands_ignored"]
	for reason: String in ignored:
		print("%-32s %s" % ["ignored: " + reason, ignored[reason]])
