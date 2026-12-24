class_name ActorData
extends RefCounted
## One actor as plain data, in both directions. The format is in `docs/scenarios.md`.

const KEYS: Array[String] = ["position", "speed", "max_health", "detection", "attack"]
const OPTIONAL_KEYS: Array[String] = ["hunts"]


static func read_stats(data: Dictionary, where: String, check: DataCheck) -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = check.number(data, "speed", where)
	stats.max_health = check.integer(data, "max_health", where)
	stats.detection = check.number(data, "detection", where)
	var attack := check.object(
		data.get("attack", {}), where + " attack", ["damage", "reach", "cooldown_ticks"]
	)
	stats.attack = _read_attack(attack, where, check)
	for key: String in ["speed", "detection"]:
		check.at_least(data, key, 0, where)
	check.at_least(data, "max_health", 1, where)
	for key: String in ["damage", "reach", "cooldown_ticks"]:
		check.at_least(attack, key, 0, where)
	return stats


## All zeros means no attack, which is how `write` saves it, so that a replay matches the live run.
static func _read_attack(data: Dictionary, where: String, check: DataCheck) -> AttackStats:
	var attack := AttackStats.new()
	attack.damage = check.integer(data, "damage", where)
	attack.reach = check.number(data, "reach", where)
	attack.cooldown_ticks = check.integer(data, "cooldown_ticks", where)
	if attack.damage == 0 and attack.reach == 0 and attack.cooldown_ticks == 0:
		return null
	return attack


## A `prey` of 0 means that the actor hunts nobody.
static func write(stats: ActorStats, position: Vector2, prey: int) -> Dictionary:
	var data := {
		"position": [position.x, position.y],
		"speed": stats.speed,
		"max_health": stats.max_health,
		"detection": stats.detection,
		"attack": _attack_data(stats.attack),
	}
	if prey != 0:
		data["hunts"] = prey
	return data


## An actor without an attack, such as a training target, is written with all zeros.
static func _attack_data(attack: AttackStats) -> Dictionary:
	if attack == null:
		return {"damage": 0, "reach": 0, "cooldown_ticks": 0}
	return {"damage": attack.damage, "reach": attack.reach, "cooldown_ticks": attack.cooldown_ticks}
