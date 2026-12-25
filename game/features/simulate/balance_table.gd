class_name BalanceTable
extends RefCounted
## The variants of the dungeon rules for `task balance`: one number of one kind changed, on copies,
## so that the data of the game stays as it is.

const NUMBERS: Array[String] = ["health", "damage"]
const FACTORS: Array[float] = [0.75, 1.25]


## The rules as they are, then each variant: `name` and `rules`.
static func variants(rules: DungeonRules) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [{"name": "as it is", "rules": rules}]
	var kinds := _kinds(rules)
	for kind in kinds.size():
		var title := kinds[kind].resource_path.get_file().get_basename()
		for number in NUMBERS:
			for factor in FACTORS:
				var percent := roundi((factor - 1.0) * 100)
				var label := "%s %s %+d%%" % [title, number, percent]
				rows.append({"name": label, "rules": changed(rules, kind, number, factor)})
	return rows


## A copy of `rules` in which the `number` of one kind is `factor` times as large. The kinds are
## the enemy, then `more_enemies`, then the healer.
static func changed(rules: DungeonRules, kind: int, number: String, factor: float) -> DungeonRules:
	var stats: ActorStats = _kinds(rules)[kind].duplicate()
	if number == "health":
		stats.max_health = roundi(stats.max_health * factor)
	else:
		stats.attack = stats.attack.duplicate()
		stats.attack.damage = roundi(stats.attack.damage * factor)
	var copy: DungeonRules = rules.duplicate()
	copy.more_enemies = rules.more_enemies.duplicate()
	if kind == 0:
		copy.enemy = stats
	elif kind <= copy.more_enemies.size():
		copy.more_enemies[kind - 1] = stats
	else:
		copy.healer = stats
	return copy


static func _kinds(rules: DungeonRules) -> Array[ActorStats]:
	var kinds: Array[ActorStats] = [rules.enemy]
	kinds.append_array(rules.more_enemies)
	if rules.healer != null:
		kinds.append(rules.healer)
	return kinds
