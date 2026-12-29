extends SceneTree
## Prints the gold of each run of the careful robot, for balancing the prices: a run it wins and a
## run it loses take turns, and it pays the blacksmith as soon as it can. A won run is the next seed
## that the robot wins; a lost one keeps the gold of the first floor of the next seed. Run it with
## `godot --headless --path game -s <this file> -- <class> <first seed>`.

const RUNS := 12


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var id := args[0] if args.size() > 0 else HeroClasses.WARRIOR
	_career(id, args[1].to_int() if args.size() > 1 else 1)
	quit()


func _career(id: String, first: int) -> void:
	var table := GoldData.TABLE
	var gold := 0
	var level := 0
	var seed_value := first
	print("%s\nrun  seed  result  gold  held after paying  weapon" % id)
	for run in RUNS:
		var won: bool = run % 2 == 0
		var found := _play(id, seed_value, level)
		while won and found["outcome"] != Outcome.Result.WON:
			seed_value += 1
			found = _play(id, seed_value, level)
		var taken: int = found["gold"][-1] if won else found["gold"][0]
		gold += taken
		while level < table.forge_prices.size() and gold >= table.forge_prices[level]:
			gold -= table.forge_prices[level]
			level += 1
		var said := "won" if won else "lost"
		print("%3d  %4d  %-6s  %4d  %17d  +%d" % [run + 1, seed_value, said, taken, gold, level])
		seed_value += 1


func _play(id: String, seed_value: int, level: int) -> Dictionary:
	var play := DungeonPlay.careful(seed_value, HeroClasses.named(id))
	play.checked = false
	play.takes_gold = true
	play.forge = level
	return play.play()
