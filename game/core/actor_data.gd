class_name ActorData
extends RefCounted
## One actor as plain data, in both directions. The format is in `docs/scenarios.md`.

const KEYS: Array[String] = ["position", "speed", "max_health", "detection", "attack"]
const OPTIONAL_KEYS: Array[String] = ["hunts", "body_radius", "picks_up", "drops"]


static func read_stats(data: Dictionary, where: String, check: DataCheck) -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = check.number(data, "speed", where)
	stats.max_health = check.integer(data, "max_health", where)
	stats.detection = check.number(data, "detection", where)
	# Optional: without it the actor has no body.
	stats.body_radius = check.number(data, "body_radius", where)
	var attack := check.object(
		data.get("attack", {}),
		where + " attack",
		["damage", "reach", "cooldown_ticks"],
		["prepare_ticks"]
	)
	stats.attack = AttackStats.new()
	stats.attack.damage = check.integer(attack, "damage", where)
	stats.attack.reach = check.number(attack, "reach", where)
	stats.attack.cooldown_ticks = check.integer(attack, "cooldown_ticks", where)
	# Optional: without it the attack hits at once.
	stats.attack.prepare_ticks = check.integer(attack, "prepare_ticks", where)
	for key: String in ["speed", "detection", "body_radius"]:
		check.at_least(data, key, 0, where)
	check.at_least(data, "max_health", 1, where)
	for key: String in ["damage", "reach", "cooldown_ticks", "prepare_ticks"]:
		check.at_least(attack, key, 0, where)
	stats.picks_up = check.boolean(data, "picks_up", where)
	if data.has("drops"):
		stats.drops = LootData.read_drops(data["drops"], where + " drops", check)
	return stats


## A `prey` of 0 means that the actor hunts nobody.
static func write(stats: ActorStats, position: Vector2, prey: int) -> Dictionary:
	var data := {
		"position": [position.x, position.y],
		"speed": stats.speed,
		"max_health": stats.max_health,
		"detection": stats.detection,
		"attack": _attack_data(stats.attack),
	}
	# Left out at 0, so that older recordings are written as before.
	if stats.body_radius > 0:
		data["body_radius"] = stats.body_radius
	if prey != 0:
		data["hunts"] = prey
	# Left out when unused, so that older recordings are written as before.
	if stats.picks_up:
		data["picks_up"] = true
	if stats.drops != null:
		data["drops"] = LootData.write_drops(stats.drops)
	return data


## An actor without an attack, such as a training target, is written with all zeros.
static func _attack_data(attack: AttackStats) -> Dictionary:
	if attack == null:
		return {"damage": 0, "reach": 0, "cooldown_ticks": 0}
	var data := {"damage": attack.damage, "reach": attack.reach}
	data["cooldown_ticks"] = attack.cooldown_ticks
	# Left out at 0, so that older recordings are written as before.
	if attack.prepare_ticks > 0:
		data["prepare_ticks"] = attack.prepare_ticks
	return data
