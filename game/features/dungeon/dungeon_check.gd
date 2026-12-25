extends SceneTree
## `task dungeon`: prints the floors of the first run and checks those of many seeds, in limited
## time. Arguments after `--`: how many seeds.

const RULES: DungeonRules = DungeonDescent.RULES
const FLOORS: RunFloors = DungeonDescent.FLOORS
## Every floor of 10,000 seeds takes about 50 s on 4 processors.
const LIMIT_SECONDS := 120.0
## The most that making one dungeon may take, on average, on a processor that all of them share.
const LIMIT_MS_PER_DUNGEON := 20.0


func _init() -> void:
	var count := int(OS.get_cmdline_user_args()[0])
	var problem := _problem()
	if count < 1 or not problem.is_empty():
		printerr("Nothing to check: %d seeds. %s" % [count, problem])
		quit(1)
		return
	for floor_number in range(1, FLOORS.count() + 1):
		var first := FLOORS.dungeon(RULES, 1, floor_number)
		print("Seed 1, floor %d\n%s\n" % [floor_number, first.text()])
	quit(0 if _check(count) else 1)


## What is wrong with the numbers of some floor, or "".
func _problem() -> String:
	for floor_number in range(1, FLOORS.count() + 1):
		var problem := FLOORS.rules(RULES, floor_number).problem()
		if not problem.is_empty():
			return "Floor %d: %s" % [floor_number, problem]
	return ""


func _check(count: int) -> bool:
	var started := Time.get_ticks_msec()
	var found: Array[Dictionary] = []
	found.resize(count)
	var check := func(index: int) -> void: found[index] = _check_run(index + 1)
	var group := WorkerThreadPool.add_group_task(check, count, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(group)
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	var failed := 0
	var making := 0
	for index in count:
		making += found[index]["usec"]
		if not found[index]["faults"].is_empty():
			failed += 1
			printerr("Seed %d: %s" % [index + 1, ", ".join(found[index]["faults"])])
	var milliseconds := making / 1000.0 / (count * FLOORS.count())
	print("Checked %d seeds in %.1f s: %d with faults" % [count, seconds, failed])
	print("Making a dungeon took %.2f ms on average" % milliseconds)
	return failed == 0 and seconds < LIMIT_SECONDS and milliseconds < LIMIT_MS_PER_DUNGEON


## The `faults` of every floor of the run of `seed_value`, and the `usec` it took to make them.
func _check_run(seed_value: int) -> Dictionary:
	var faults := PackedStringArray()
	var making := 0
	for floor_number in range(1, FLOORS.count() + 1):
		var before := Time.get_ticks_usec()
		var dungeon := FLOORS.dungeon(RULES, seed_value, floor_number)
		making += Time.get_ticks_usec() - before
		for fault: String in DungeonFaults.of(FLOORS.rules(RULES, floor_number), dungeon):
			faults.append("floor %d: %s" % [floor_number, fault])
	return {"faults": faults, "usec": making}
