class_name BurnData
extends RefCounted
## The burning ground of a bolt as plain data, in the data of its attack.

const KEYS: Array[String] = ["burn_ticks", "burn_damage", "burn_every_ticks"]


static func read_into(
	attack: AttackStats, data: Dictionary, where: String, check: DataCheck
) -> void:
	for key: String in KEYS:
		attack.set(key, check.integer(data, key, where))


## Left out without one, so that older recordings are written as before.
static func write(attack: AttackStats, data: Dictionary) -> void:
	if attack.burn_ticks > 0:
		for key: String in KEYS:
			data[key] = attack.get(key)
