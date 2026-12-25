extends SceneTree
## The `task bench` command (docs/metrics.md). Arguments after `--`:
## `round <file>` measures each size once and saves it.
## `report <folder>` combines the saved rounds, prints them and saves `result.json`.
## `compare <base> <head> <out>` saves which times of two files of `task measure` are only noise.

const SIZES: Array[int] = [2, 50, 200]
const TICKS := 1200
## Ticks of a fight that nobody measures, so that the engine is warm.
const WARM_UP := 120


func _initialize() -> void:
	# A script error below leaves this exit code.
	quit(1)
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "round" and _round(args[1]):
		quit(0)
	elif args.size() == 2 and args[0] == "report" and _report(args[1]):
		quit(0)
	elif args.size() == 4 and args[0] == "compare" and _compare(args[1], args[2], args[3]):
		quit(0)


func _round(path: String) -> bool:
	BenchFight.measure(SIZES[-1], WARM_UP)
	var result := {}
	for size in SIZES:
		result[str(size)] = _entry(BenchFight.measure(size, TICKS))
	var size := BenchFight.WALLED_SIZE
	var walled := BenchFight.measure(size, TICKS, BenchFight.Floor.WALLED)
	result["%d walled" % size] = _entry(walled)
	var shut := BenchFight.measure(size, TICKS, BenchFight.Floor.SHUT)
	result["%d shut" % size] = _entry(shut)
	return _save(path, result)


func _entry(repetition: Dictionary) -> Dictionary:
	var times: PackedFloat64Array = repetition["times"]
	return {
		"hash": repetition["hash"],
		"average": Stats.average(times),
		"p95": Stats.percentile_95(times),
		"slowest": Array(times).max(),
	}


func _report(folder: String) -> bool:
	var current := _combined(folder, "current")
	var base := _combined(folder, "base")
	if current.is_empty():
		return false
	var lines := BenchReport.single(current)
	var saved := {"current": current}
	if not base.is_empty():
		lines = BenchReport.comparison(base, current)
		saved["base"] = base
		saved["noise"] = BenchReport.noise(base, current)
	print("\n".join(lines))
	return _save(folder.path_join("result.json"), saved)


func _compare(base_path: String, head_path: String, out: String) -> bool:
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base_path))
	var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(head_path))
	return _save(out, {"noise": BenchReport.noise(base["rules"], head["rules"])})


## Empty when the folder has no round of this version.
func _combined(folder: String, version: String) -> Dictionary:
	var rounds: Array[Dictionary] = []
	for file in DirAccess.get_files_at(folder):
		if file.begins_with(version + "-") and file.ends_with(".json"):
			var text := FileAccess.get_file_as_string(folder.path_join(file))
			rounds.append(JSON.parse_string(text))
	return {} if rounds.is_empty() else BenchReport.combine(rounds)


func _save(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	# Unsorted keys keep the sizes in the order they are measured.
	file.store_string(JSON.stringify(data, "\t", false))
	return true
