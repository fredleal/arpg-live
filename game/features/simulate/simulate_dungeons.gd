extends SceneTree
## The dungeon part of `task simulate` (docs/simulate.md): plays dungeons with one robot, prints
## and saves the report and any failing recording, and exits with 1 when a rule broke.
## Arguments after `--`: the first seed, the number of dungeons, the output folder and the robot:
## `simple`, `careful` or `walking`. The environment variable `HERO_CLASS` chooses the class.
##
## `scripts/simulate-dungeons.sh` shares the dungeons among several of these: with `part <n>
## <parts>` it only saves the results of that part, and with `sum <parts>` it reports them all.

const ROBOTS: Array[String] = ["simple", "careful", "walking"]

var _first_seed: int
var _runs: int
var _folder: String
var _robot := "simple"
var _class: HeroClass


func _initialize() -> void:
	# A script error below leaves this exit code.
	quit(1)
	var args := OS.get_cmdline_user_args()
	if not _read(args):
		printerr("SEED and DUNGEONS must be whole numbers and the robot one of %s" % [ROBOTS])
	elif not _read_class():
		printerr("HERO_CLASS must be the name of a class, such as mage")
	elif _do(args.slice(4)):
		quit(0)


func _read(args: PackedStringArray) -> bool:
	if args.size() < 3 or not args[0].is_valid_int() or not args[1].is_valid_int():
		return false
	_first_seed = args[0].to_int()
	_runs = args[1].to_int()
	_folder = args[2]
	if args.size() > 3:
		_robot = args[3]
	DirAccess.make_dir_recursive_absolute(_folder)
	return _runs > 0 and _robot in ROBOTS


## A name that no class has gives the warrior, which would be reported as another class.
func _read_class() -> bool:
	var asked := OS.get_environment("HERO_CLASS")
	_class = HeroClasses.named(asked)
	return asked.is_empty() or _class.id() == asked


func _do(job: PackedStringArray) -> bool:
	if job.is_empty():
		return _report(_play(_first_seed, _runs))
	if job[0] == "sum":
		return _sum(job[1].to_int())
	var part := job[1].to_int()
	var share := DungeonReport.share(_runs, part, job[2].to_int())
	return _save_part(part, _play(_first_seed + share.x, share.y))


func _play(first_seed: int, runs: int) -> Array[Dictionary]:
	return DungeonReport.play(first_seed, runs, _robot != "simple", _class, _robot == "walking")


func _part_path(part: int) -> String:
	return _folder.path_join("%s-%d.part" % [_robot, part])


func _save_part(part: int, results: Array[Dictionary]) -> bool:
	var file := FileAccess.open(_part_path(part), FileAccess.WRITE)
	return file != null and file.store_var(results)


func _sum(parts: int) -> bool:
	var results: Array[Dictionary] = []
	for part in parts:
		results.append_array(FileAccess.open(_part_path(part), FileAccess.READ).get_var())
		DirAccess.remove_absolute(_part_path(part))
	return results.size() == _runs and _report(results)


func _report(results: Array[Dictionary]) -> bool:
	var report := DungeonReport.of(_first_seed, results)
	if _robot != "simple":
		var ticks := DungeonPlay.HABITS.reaction_ticks
		report["reaction_seconds"] = ticks / float(Simulation.TICKS_PER_SECOND)
	var failure: Dictionary = report["failure"]
	if not failure.is_empty():
		var path := _folder.path_join("failure-dungeon-seed-%d.json" % failure["seed"])
		Recording.save_file(path, failure["recording"])
		failure["recording"] = path.get_file()
	# A recording is a JSON object too, so it saves the report.
	var name := "dungeons.json" if _robot == "simple" else "%s-dungeons.json" % _robot
	var saved := Recording.save_file(_folder.path_join(name), report)
	_print("%s robot as the %s" % [_robot, _class.id()], report)
	return saved == OK and failure.is_empty()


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
