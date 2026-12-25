class_name FloorRules
extends Resource
## How one floor of a run differs from the others, so that it is data. The rest of its numbers are
## those of the `DungeonRules` that every floor shares.

## The kinds of enemies, as `DungeonRules` takes them.
@export var enemy: ActorStats
@export var more_enemies: Array[ActorStats] = []
@export var healer: ActorStats
@export var boss: ActorStats
## Per room, except the one the hero starts in.
@export var enemies_min: int
@export var enemies_max: int
## Of the health and the damage that each kind has in its own file.
@export var health_percent := 100
@export var damage_percent := 100


func applied_to(base: DungeonRules) -> DungeonRules:
	var rules: DungeonRules = base.duplicate()
	rules.enemy = _of_floor(enemy)
	var others: Array[ActorStats] = []
	others.assign(more_enemies.map(_of_floor))
	rules.more_enemies = others
	rules.healer = _of_floor(healer)
	rules.boss = _of_floor(boss)
	rules.enemies_min = enemies_min
	rules.enemies_max = enemies_max
	return rules


## `stats` with this much of its health and damage. At 100 it is `stats` itself, and a copy is
## named after the file of `stats`, so that its kind is still known.
static func scaled(stats: ActorStats, health: int, damage: int) -> ActorStats:
	if health == 100 and damage == 100:
		return stats
	var copy: ActorStats = stats.duplicate()
	copy.resource_name = stats.resource_path.get_file().get_basename()
	copy.max_health = _percent(stats.max_health, health)
	copy.attack = _weapon(stats.attack, damage)
	copy.volley = _weapon(stats.volley, damage)
	return copy


func _of_floor(stats: ActorStats) -> ActorStats:
	return scaled(stats, health_percent, damage_percent) if stats != null else null


static func _weapon(attack: AttackStats, percent: int) -> AttackStats:
	if attack == null:
		return null
	var copy: AttackStats = attack.duplicate()
	copy.damage = _percent(attack.damage, percent)
	return copy


## Rounded, and never down to nothing.
static func _percent(value: int, percent: int) -> int:
	return maxi((value * percent + 50) / 100, mini(value, 1))
