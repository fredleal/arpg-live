extends SceneTree
## Prints the dungeons that the robot of each class wins with and without its rare weapon.
## godot --headless --path game -s res://features/simulate/rare_table.gd -- 100 [class]

const RARE: Dictionary[String, String] = {
	"warrior": "jailer_cleaver", "archer": "starling_bow", "mage": "drowned_staff"
}


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	var runs := int(arguments[0]) if arguments.size() > 0 else 20
	print("| Class | Dungeons | Wins without | Wins with | Broken rules |")
	print("| --- | --- | --- | --- | --- |")
	var only := arguments[1] if arguments.size() > 1 else ""
	for id: String in RARE:
		if not only.is_empty() and id != only:
			continue
		var rare: Item = load("res://features/loot/weapons/%s.tres" % RARE[id])
		var without := _play(id, runs, [])
		var with := _play(id, runs, [rare])
		var broken := without.y + with.y
		print("| %s | %d | %d | %d | %d |" % [id, runs, without.x, with.x, broken])
	quit()


## The wins and the broken rules.
func _play(id: String, runs: int, brought: Array[Item]) -> Vector2i:
	var found := Vector2i.ZERO
	for seed_value in range(1, runs + 1):
		var hero_class := HeroClasses.named(id)
		# The simple robot of the archer is the one that knows its skills.
		var play := DungeonPlay.careful(seed_value, hero_class)
		if id == "archer":
			play = DungeonPlay.new(seed_value, hero_class)
		play.brought = brought
		var result := play.play()
		found.x += int(result["outcome"] == Outcome.Result.WON)
		found.y += int(not result["failure"].is_empty())
	return found
