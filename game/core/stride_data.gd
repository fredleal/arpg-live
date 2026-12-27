class_name StrideData
extends RefCounted
## Attacking while walking as plain data. The format is in `docs/scenarios.md`.


## All optional: without `walk_percent` the actor stands for this attack.
static func read_into(
	attack: AttackStats, data: Dictionary, where: String, name: String, check: DataCheck
) -> void:
	attack.walk_percent = check.integer(data, "walk_percent", where)
	attack.walk_ticks = check.integer(data, "walk_ticks", where)
	attack.step = check.number(data, "step", where)
	if attack.walk_percent > 100:
		check.fail(where, "'walk_percent' must be at most 100")
	if attack.walk_percent > 0 and name not in ["attack", "blow", "heavy"]:
		check.fail(where, "'walk_percent' is only in 'attack', 'blow' and 'heavy'")
	var walks := name == "attack" and attack.walk_percent > 0
	if walks and attack.prepare_ticks > 0:
		check.fail(where, "an 'attack' with 'walk_percent' has no 'prepare_ticks'")
	if not walks and (attack.walk_ticks > 0 or attack.step > 0.0):
		check.fail(where, "'walk_ticks' and 'step' need an 'attack' with 'walk_percent'")


## Left out at 0, as the other keys of an attack are.
static func write(attack: AttackStats, data: Dictionary) -> void:
	if attack.walk_percent > 0:
		data["walk_percent"] = attack.walk_percent
	if attack.walk_ticks > 0:
		data["walk_ticks"] = attack.walk_ticks
	if attack.step > 0.0:
		data["step"] = attack.step
