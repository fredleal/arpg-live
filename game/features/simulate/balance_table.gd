class_name BalanceTable
extends RefCounted
## The variants of the dungeon rules for `task balance`: one number of one kind changed, on copies,
## so that the data of the game stays as it is.

const NUMBERS: Array[String] = ["health", "damage"]
const FACTORS: Array[float] = [0.75, 1.25]


## The rules as they are, then each variant: `name` and `rules`.
static func variants(rules: DungeonRules) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [{"name": "as it is", "rules": rules}]
	for kind in rules.more_enemies.size() + 1:
		var stats := rules.enemy if kind == 0 else rules.more_enemies[kind - 1]
		var title := stats.resource_path.get_file().get_basename()
		for number in NUMBERS:
			for factor in FACTORS:
				var percent := roundi((factor - 1.0) * 100)
				var label := "%s %s %+d%%" % [title, number, percent]
				rows.append({"name": label, "rules": changed(rules, kind, number, factor)})
	return rows


## A copy of `rules` in which the `number` of one kind is `factor` times as large. Kind 0 is the
## first enemy, the others are `more_enemies`.
static func changed(rules: DungeonRules, kind: int, number: String, factor: float) -> DungeonRules:
	var copy: DungeonRules = rules.duplicate()
	copy.more_enemies = rules.more_enemies.duplicate()
	var stats: ActorStats = (rules.enemy if kind == 0 else copy.more_enemies[kind - 1]).duplicate()
	if number == "health":
		stats.max_health = roundi(stats.max_health * factor)
	else:
		stats.attack = stats.attack.duplicate()
		stats.attack.damage = roundi(stats.attack.damage * factor)
	if kind == 0:
		copy.enemy = stats
	else:
		copy.more_enemies[kind - 1] = stats
	return copy
