extends SceneTree
## The dungeon part of `task simulate` (docs/simulate.md): plays the dungeons with both robots,
## prints and saves the reports and any failing recording, and exits with 1 when a rule broke.
## Arguments after `--`: the first seed, the number of dungeons, the output folder and, for the
## `CarefulRobot` or the `WalkingRobot`, `careful` or `walking`. The environment variable
## `HERO_CLASS` chooses the class of the hero.


func _initialize() -> void:
	# A script error below leaves this exit code.
	quit(1)
	var args := OS.get_cmdline_user_args()
	if args.size() < 3 or not args[0].is_valid_int() or not args[1].is_valid_int():
		printerr("SEED and DUNGEONS must be whole numbers")
	elif _simulate(args[0].to_int(), args[1].to_int(), args[2], args.slice(3)):
		quit(0)


func _simulate(first_seed: int, runs: int, folder: String, robot: PackedStringArray) -> bool:
	var walking := robot.has("walking")
	var careful := walking or robot.has("careful")
	DirAccess.make_dir_recursive_absolute(folder)
	var hero_class := HeroClasses.named(OS.get_environment("HERO_CLASS"))
	var report := DungeonReport.run(first_seed, runs, careful, hero_class, walking)
	var failure: Dictionary = report["failure"]
	if not failure.is_empty():
		var path := folder.path_join("failure-dungeon-seed-%d.json" % failure["seed"])
		Recording.save_file(path, failure["recording"])
		failure["recording"] = path.get_file()
	# A recording is a JSON object too, so it saves the report.
	var kind := "walking" if walking else "careful" if careful else "simple"
	var name := "dungeons.json" if kind == "simple" else "%s-dungeons.json" % kind
	var saved := Recording.save_file(folder.path_join(name), report)
	_print("%s robot" % kind, report)
	return saved == OK and runs > 0 and failure.is_empty()


## In one piece: the fights print at the same time.
func _print(robot: String, report: Dictionary) -> void:
	var lines: Array[String] = ["Dungeons of the %s" % robot]
	for key: String in report:
		if key != "failure":
			lines.append("%-32s %s" % [key, report[key]])
	var failure: Dictionary = report["failure"]
	if failure.is_empty():
		lines.append("No rule broke in a dungeon")
	else:
		var values := [failure["seed"], failure["tick"], failure["actor"], failure["rule"]]
		lines.append("BROKEN RULE: dungeon %d, tick %d, actor %d: %s" % values)
		lines.append("Recording: %s" % failure["recording"])
	print("\n".join(lines))
