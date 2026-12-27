class_name ArcData
extends RefCounted
## The arc of an attack as plain data. The format is in `docs/scenarios.md`.


## Optional: without it the attack hits only its target.
static func read_into(
	attack: AttackStats, data: Dictionary, where: String, check: DataCheck
) -> void:
	attack.arc_degrees = check.integer(data, "arc_degrees", where)
	if attack.arc_degrees == 0:
		return
	if not ArcRules.COSINES.has(attack.arc_degrees):
		var angles := ", ".join(ArcRules.COSINES.keys().map(str))
		check.fail(where, "'arc_degrees' must be 0 or one of %s" % angles)
	var other := attack.arrow_speed > 0.0 or attack.charge_speed > 0.0
	if other or attack.healing > 0 or attack.directions > 0:
		var keys := "'arrow_speed', 'charge_speed', 'directions' or 'healing'"
		check.fail(where, "'arc_degrees' needs no %s" % keys)
