extends SceneTree
## `task dungeon`: prints the first three dungeons and checks those of many seeds, in limited time.
## Arguments after `--`: how many seeds.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const PRINTED := 3
## The most that making one dungeon may take on average, in yardsticks: about four times what it
## takes, so a ten times slower one fails.
const LIMIT_PER_DUNGEON := 0.25
## The same for making and checking one, which bounds the whole check: about three times what it
## takes, so that a ten times slower fault check, a third of it, fails too.
const LIMIT_PER_SEED := 0.35


func _init() -> void:
	var count := int(OS.get_cmdline_user_args()[0])
	if count < 1 or not RULES.problem().is_empty():
		printerr("Nothing to check: %d seeds. %s" % [count, RULES.problem()])
		quit(1)
		return
	for seed_value in range(1, mini(count, PRINTED) + 1):
		print("Seed %d\n%s\n" % [seed_value, DungeonGenerator.generate(RULES, seed_value).text()])
	quit(0 if _check(count) else 1)


func _check(count: int) -> bool:
	var yardstick := Yardstick.usec()
	var started := Time.get_ticks_msec()
	var making := 0
	var failed := 0
	for seed_value in range(1, count + 1):
		var before := Time.get_ticks_usec()
		var dungeon := DungeonGenerator.generate(RULES, seed_value)
		making += Time.get_ticks_usec() - before
		var faults := DungeonFaults.of(RULES, dungeon)
		if not faults.is_empty():
			failed += 1
			printerr("Seed %d: %s" % [seed_value, ", ".join(faults)])
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	var milliseconds := making / 1000.0 / count
	var yardsticks := Yardstick.count(float(making) / count, yardstick)
	var whole := Yardstick.count(seconds * 1_000_000 / count, yardstick)
	print("Checked %d seeds in %.1f s: %d with faults" % [count, seconds, failed])
	print("Making a dungeon took %.2f ms on average, %.3f yardsticks" % [milliseconds, yardsticks])
	print("Making and checking one took %.3f yardsticks on average" % whole)
	return failed == 0 and yardsticks < LIMIT_PER_DUNGEON and whole < LIMIT_PER_SEED
