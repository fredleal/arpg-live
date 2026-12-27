class_name ChargeData
extends RefCounted
## The charge of an attack as plain data. The format is in `docs/scenarios.md`.


## Optional: without them the attack is no charge.
static func read_into(
	attack: AttackStats, data: Dictionary, where: String, check: DataCheck
) -> void:
	attack.charge_speed = check.number(data, "charge_speed", where)
	attack.stun_ticks = check.integer(data, "stun_ticks", where)
	var runs := attack.charge_speed > 0.0
	if runs and (attack.prepare_ticks <= 0 or attack.arrow_speed > 0.0 or attack.healing > 0):
		check.fail(where, "'charge_speed' needs 'prepare_ticks', and no 'arrow_speed' or 'healing'")
	if not runs and attack.stun_ticks > 0:
		check.fail(where, "'stun_ticks' needs 'charge_speed'")
