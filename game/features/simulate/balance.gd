extends SceneTree
## One part of `task balance` (docs/simulate.md): plays its share of the dungeons with each variant
## of `BalanceTable` and the `CarefulRobot`, and prints how many were won. It checks no rules.
## Arguments after `--`: the first seed, the number of dungeons, this part and the number of parts.


func _initialize() -> void:
	# A script error below leaves this exit code.
	quit(1)
	var args := OS.get_cmdline_user_args()
	if (
		args.size() != 4
		or not Array(args).all(func(each: String) -> bool: return each.is_valid_int())
	):
		printerr("SEED and DUNGEONS must be whole numbers")
		return
	var first := args[0].to_int()
	var seeds := range(first + args[2].to_int(), first + args[1].to_int(), args[3].to_int())
	var rows := BalanceTable.variants(DungeonPlay.RULES)
	for index in rows.size():
		var won := _wins(seeds, rows[index]["rules"])
		print("wins\t%d\t%s\t%d" % [index, rows[index]["name"], won])
	quit(0)


func _wins(seeds: Array, rules: DungeonRules) -> int:
	var won := 0
	for seed_value: int in seeds:
		var dungeon := DungeonPlay.careful(seed_value)
		dungeon.rules = rules
		# One whole dungeon: the floors would replace the kinds that the table changes.
		dungeon.floors = null
		dungeon.checked = false
		won += int(dungeon.play()["outcome"] == Outcome.Result.WON)
	return won
