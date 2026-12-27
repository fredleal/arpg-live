class_name ActorData
extends RefCounted
## One actor as plain data, in both directions. The format is in `docs/scenarios.md`.

const KEYS: Array[String] = ["position", "speed", "max_health", "detection", "attack"]
## At the start of a run only: an enemy of a wave carries nothing.
const RUN_KEYS: Array[String] = OPTIONAL_KEYS + ["carries"]
const OPTIONAL_KEYS: Array[String] = [
	"hunts",
	"body_radius",
	"keep_distance",
	"picks_up",
	"drops",
	"volley",
	"heal",
	"haste",
	"room",
	"wears",
	"dash",
	"blow",
	"quick",
	"side",
	"seeks",
]
const ATTACK_OPTIONAL: Array[String] = [
	"prepare_ticks",
	"arrow_speed",
	"directions",
	"healing",
	"charge_speed",
	"stun_ticks",
	"element",
	"arc_degrees",
	"burst_radius",
	"line_width",
	"push",
]


static func read_stats(data: Dictionary, where: String, check: DataCheck) -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = check.number(data, "speed", where)
	stats.max_health = check.integer(data, "max_health", where)
	stats.detection = check.number(data, "detection", where)
	# Optional: without them the actor has no body and never steps back.
	stats.body_radius = check.number(data, "body_radius", where)
	stats.keep_distance = check.number(data, "keep_distance", where)
	stats.attack = read_attack(data.get("attack", {}), where, "attack", check)
	if data.has("volley"):
		stats.volley = read_attack(data["volley"], where, "volley", check)
	if data.has("heal"):
		stats.heal = read_attack(data["heal"], where, "heal", check)
	stats.haste = check.number(data, "haste", where)
	stats.side = check.integer(data, "side", where)
	AbilityData.read_into(stats, data, where, check)
	if data.has("dash"):
		stats.dash = DashData.read(data["dash"], where + " dash", check)
	for key: String in ["speed", "detection", "body_radius", "keep_distance", "haste", "side"]:
		check.at_least(data, key, 0, where)
	check.at_least(data, "max_health", 1, where)
	stats.seeks = check.boolean(data, "seeks", where)
	stats.picks_up = check.boolean(data, "picks_up", where)
	if data.has("drops"):
		stats.drops = LootData.read_drops(data["drops"], where + " drops", check)
	return stats


## What the actor wears and carries at the start.
static func read_brought(data: Dictionary, where: String, check: DataCheck) -> Array[Item]:
	return LootData.read_brought(data, where, check)


static func read_attack(
	value: Variant, where: String, name: String, check: DataCheck
) -> AttackStats:
	var data := check.object(
		value, where + " " + name, ["damage", "reach", "cooldown_ticks"], ATTACK_OPTIONAL
	)
	var attack := AttackStats.new()
	attack.damage = check.integer(data, "damage", where)
	attack.reach = check.number(data, "reach", where)
	attack.cooldown_ticks = check.integer(data, "cooldown_ticks", where)
	# Optional: without them the attack hits at once, and its arrows, if any, fly at the target.
	attack.prepare_ticks = check.integer(data, "prepare_ticks", where)
	attack.arrow_speed = check.number(data, "arrow_speed", where)
	attack.directions = check.integer(data, "directions", where)
	attack.healing = check.integer(data, "healing", where)
	_read_charge(attack, data, where, check)
	_read_shape(attack, data, where, name, check)
	attack.burst_radius = check.number(data, "burst_radius", where)
	attack.element = ReactionData.read_element(data, where, check)
	for key: String in data:
		check.at_least(data, key, 0, where)
	_check_directions(attack, where, check)
	if name != "blow" and attack.burst_radius > 0.0 and attack.arrow_speed <= 0.0:
		check.fail(where, "'burst_radius' needs 'arrow_speed', except in 'blow'")
	if (name == "heal") != (attack.healing > 0):
		check.fail(where, "'healing' must be above 0 in 'heal', and only there")
	if name == "heal" and (attack.damage > 0 or attack.arrow_speed > 0.0):
		check.fail(where, "'heal' has no 'damage' and no 'arrow_speed'")
	return attack


static func _read_shape(
	attack: AttackStats, data: Dictionary, where: String, name: String, check: DataCheck
) -> void:
	ArcData.read_into(attack, data, where, check)
	AbilityData.read_shape(attack, data, where, name, check)


static func _check_directions(attack: AttackStats, where: String, check: DataCheck) -> void:
	if attack.directions > 0 and ArrowRules.AROUND.size() % attack.directions != 0:
		check.fail(where, "'directions' must be 0, 1, 2, 4 or 8")
	if attack.directions > 1 and (attack.arrow_speed <= 0.0 or attack.prepare_ticks <= 0):
		check.fail(where, "'directions' above 1 needs 'arrow_speed' and 'prepare_ticks'")


## Optional: without them the attack is no charge.
static func _read_charge(
	attack: AttackStats, data: Dictionary, where: String, check: DataCheck
) -> void:
	attack.charge_speed = check.number(data, "charge_speed", where)
	attack.stun_ticks = check.integer(data, "stun_ticks", where)
	var runs := attack.charge_speed > 0.0
	if runs and (attack.prepare_ticks <= 0 or attack.arrow_speed > 0.0 or attack.healing > 0):
		check.fail(where, "'charge_speed' needs 'prepare_ticks', and no 'arrow_speed' or 'healing'")
	if not runs and attack.stun_ticks > 0:
		check.fail(where, "'stun_ticks' needs 'charge_speed'")


## A `prey` of 0 means that the actor hunts nobody.
static func write(stats: ActorStats, position: Vector2, prey: int) -> Dictionary:
	var data := {
		"position": [position.x, position.y],
		"speed": stats.speed,
		"max_health": stats.max_health,
		"detection": stats.detection,
		"attack": attack_data(stats.attack),
	}
	# Left out at 0, so that older recordings are written as before.
	if stats.body_radius > 0:
		data["body_radius"] = stats.body_radius
	if stats.keep_distance > 0.0:
		data["keep_distance"] = stats.keep_distance
	if stats.volley != null:
		data["volley"] = attack_data(stats.volley)
	if stats.heal != null:
		data["heal"] = attack_data(stats.heal)
	if stats.haste > 0.0:
		data["haste"] = stats.haste
	if prey != 0:
		data["hunts"] = prey
	_write_extras(stats, data)
	return data


## Left out when unused, so that older recordings are written as before.
static func _write_extras(stats: ActorStats, data: Dictionary) -> void:
	if stats.side != 0:
		data["side"] = stats.side
	if stats.seeks:
		data["seeks"] = true
	if stats.picks_up:
		data["picks_up"] = true
	if stats.drops != null:
		data["drops"] = LootData.write_drops(stats.drops)
	if stats.dash != null:
		data["dash"] = DashData.write(stats.dash)
	if stats.blow != null:
		data["blow"] = attack_data(stats.blow)
	if stats.quick != null:
		data["quick"] = attack_data(stats.quick)


## An actor without an attack, such as a training target, is written with all zeros.
static func attack_data(attack: AttackStats) -> Dictionary:
	if attack == null:
		return {"damage": 0, "reach": 0, "cooldown_ticks": 0}
	var data := {"damage": attack.damage, "reach": attack.reach}
	data["cooldown_ticks"] = attack.cooldown_ticks
	# Left out at 0, so that older recordings are written as before.
	if attack.prepare_ticks > 0:
		data["prepare_ticks"] = attack.prepare_ticks
	if attack.arrow_speed > 0.0:
		data["arrow_speed"] = attack.arrow_speed
	if attack.directions > 0:
		data["directions"] = attack.directions
	if attack.healing > 0:
		data["healing"] = attack.healing
	if attack.charge_speed > 0.0:
		data["charge_speed"] = attack.charge_speed
		data["stun_ticks"] = attack.stun_ticks
	if attack.arc_degrees > 0:
		data["arc_degrees"] = attack.arc_degrees
	if attack.burst_radius > 0.0:
		data["burst_radius"] = attack.burst_radius
	AbilityData.write_shape(attack, data)
	if attack.element != ElementState.Element.NONE:
		data["element"] = ReactionData.element_name(attack.element)
	return data
