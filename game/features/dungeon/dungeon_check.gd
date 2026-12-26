extends SceneTree
## `task dungeon`: prints the floors of the first run and checks those of many seeds, in limited
## time. Arguments after `--`: how many seeds.

const RULES: DungeonRules = DungeonDescent.RULES
const FLOORS: RunFloors = DungeonDescent.FLOORS
## The most that making one dungeon may take on average, in yardsticks. All processors work at once
## and the yardstick is one alone, so it takes about 0.1: about four times that, so that a ten times
## slower one fails.
const LIMIT_PER_DUNGEON := 0.4
## The same for the fault check alone, so that the time to make one cannot hide a slower check. It
## takes 0.04 to 0.08: a ten times slower one takes 0.4 or more.
const LIMIT_PER_FAULT_CHECK := 0.3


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
	var yardstick := Yardstick.usec()
	var started := Time.get_ticks_msec()
	var found: Array[Dictionary] = []
	found.resize(count)
	var check := func(index: int) -> void: found[index] = _check_run(index + 1)
	var group := WorkerThreadPool.add_group_task(check, count, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(group)
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	print("Checked %d seeds in %.1f s" % [count, seconds])
	var fast := _fast_enough(found, yardstick)
	return _faultless(found) and fast


## Prints the faults of each seed.
func _faultless(found: Array[Dictionary]) -> bool:
	var failed := 0
	for index in found.size():
		if not found[index]["faults"].is_empty():
			failed += 1
			printerr("Seed %d: %s" % [index + 1, ", ".join(found[index]["faults"])])
	print("%d seeds with faults" % failed)
	return failed == 0


func _fast_enough(found: Array[Dictionary], yardstick: int) -> bool:
	var making := 0
	var checking := 0
	for run in found:
		making += run["usec"]
		checking += run["whole_usec"]
	var dungeons := float(found.size() * FLOORS.count())
	var after := Yardstick.usec()
	var yardsticks := Yardstick.count(making / dungeons, yardstick, after)
	var faults := Yardstick.count((checking - making) / dungeons, yardstick, after)
	var milliseconds := making / 1000.0 / dungeons
	print("Making a dungeon took %.2f ms on average, %.3f yardsticks" % [milliseconds, yardsticks])
	print("Checking one for faults took %.3f yardsticks on average" % faults)
	return yardsticks < LIMIT_PER_DUNGEON and faults < LIMIT_PER_FAULT_CHECK


## The `faults` of every floor of the run of `seed_value`, the `usec` it took to make them and the
## `whole_usec` with the check.
func _check_run(seed_value: int) -> Dictionary:
	var started := Time.get_ticks_usec()
	var faults := PackedStringArray()
	var making := 0
	for floor_number in range(1, FLOORS.count() + 1):
		var before := Time.get_ticks_usec()
		var dungeon := FLOORS.dungeon(RULES, seed_value, floor_number)
		making += Time.get_ticks_usec() - before
		for fault: String in DungeonFaults.of(FLOORS.rules(RULES, floor_number), dungeon):
			faults.append("floor %d: %s" % [floor_number, fault])
	var whole := Time.get_ticks_usec() - started
	return {"faults": faults, "usec": making, "whole_usec": whole}
