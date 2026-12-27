class_name CompanionData
extends RefCounted
## The companion as plain data, in both directions. The format is in `docs/scenarios.md`.

const KEYS: Array[String] = ["speed", "stay", "leash", "attack"]
const OPTIONAL_KEYS: Array[String] = [
	"position", "hits_all", "shield_limit", "shield_percent", "burst"
]
const BURST_KEYS: Array[String] = ["reach", "damage_percent", "heal_percent"]


## After the actors: without a position it starts where the hero is. A run may have no companion.
static func read_into(simulation: Simulation, run: Dictionary, check: DataCheck) -> void:
	if not run.has("companion"):
		return
	var value: Variant = run["companion"]
	var data := check.object(value, "companion", KEYS, OPTIONAL_KEYS)
	var stats := _read_stats(data, check)
	var hero := simulation.actor(Outcome.HERO)
	var at := Vector2.ZERO if hero == null else hero.position
	if data.has("position"):
		at = check.point(data, "position", "companion")
	CompanionRules.join(simulation, stats, at)


static func write(companion: SimActor) -> Dictionary:
	var stats := companion.stats as CompanionStats
	var data := {"position": [companion.position.x, companion.position.y]}
	data.merge({"speed": stats.speed, "stay": stats.stay, "leash": stats.leash})
	data["attack"] = ActorData.attack_data(stats.attack)
	if stats.hits_all:
		data["hits_all"] = true
	if stats.shield_limit > 0:
		data["shield_limit"] = stats.shield_limit
	if stats.shield_percent > 0:
		data["shield_percent"] = stats.shield_percent
	if stats.burst_reach > 0.0:
		var shares := [stats.burst_damage_percent, stats.burst_heal_percent]
		data["burst"] = {"reach": stats.burst_reach}
		data["burst"].merge({"damage_percent": shares[0], "heal_percent": shares[1]})
	return data


static func _read_burst(stats: CompanionStats, value: Variant, check: DataCheck) -> void:
	var data := check.object(value, "burst", BURST_KEYS)
	stats.burst_reach = check.number(data, "reach", "burst")
	stats.burst_damage_percent = check.integer(data, "damage_percent", "burst")
	stats.burst_heal_percent = check.integer(data, "heal_percent", "burst")
	for key: String in BURST_KEYS:
		check.at_least(data, key, 0, "burst")


static func _read_stats(data: Dictionary, check: DataCheck) -> CompanionStats:
	var stats := CompanionStats.new()
	stats.max_health = 1
	stats.speed = check.number(data, "speed", "companion")
	stats.stay = check.number(data, "stay", "companion")
	stats.leash = check.number(data, "leash", "companion")
	stats.hits_all = check.boolean(data, "hits_all", "companion")
	stats.shield_limit = check.integer(data, "shield_limit", "companion")
	stats.shield_percent = check.integer(data, "shield_percent", "companion")
	for key: String in ["speed", "stay", "leash", "shield_limit", "shield_percent"]:
		check.at_least(data, key, 0, "companion")
	if data.has("burst"):
		_read_burst(stats, data["burst"], check)
	var attack: Variant = data.get("attack", {})
	# Only a heal may have `healing`, and `ActorData` checks each by its name.
	var name := "heal" if attack is Dictionary and attack.has("healing") else "attack"
	stats.attack = ActorData.read_attack(attack, "companion", name, check)
	return stats
