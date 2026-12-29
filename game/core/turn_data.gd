class_name TurnData
extends RefCounted
## What attacks that are walked out of need, as plain data, in both directions: the turns of the
## close attacks, the recovery and the locked aim. The format is in `docs/scenarios.md`.


static func read_into(simulation: Simulation, run: Dictionary, check: DataCheck) -> void:
	simulation.close_attackers = check.integer(run, "close_attackers", "run")
	check.at_least(run, "close_attackers", 0, "run")


## Left out at 0, so that older recordings are written as before.
static func write_into(simulation: Simulation, run: Dictionary) -> void:
	if simulation.close_attackers > 0:
		run["close_attackers"] = simulation.close_attackers


static func read_attack_into(
	attack: AttackStats, data: Dictionary, where: String, check: DataCheck
) -> void:
	attack.recover_ticks = check.integer(data, "recover_ticks", where)
	attack.locks_aim = check.boolean(data, "locks_aim", where)
	attack.inner_reach = check.number(data, "inner_reach", where)
	var lasts := attack.recover_ticks > 0 or attack.locks_aim
	if lasts and attack.prepare_ticks <= 0:
		check.fail(where, "'recover_ticks' and 'locks_aim' need 'prepare_ticks'")


static func write_attack(attack: AttackStats, data: Dictionary) -> void:
	if attack.recover_ticks > 0:
		data["recover_ticks"] = attack.recover_ticks
	if attack.locks_aim:
		data["locks_aim"] = true
	if attack.inner_reach > 0.0:
		data["inner_reach"] = attack.inner_reach
