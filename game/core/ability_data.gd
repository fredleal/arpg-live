class_name AbilityData
extends RefCounted
## The abilities on command as plain data. The format is in `docs/scenarios.md`.


## All are optional: without them the actor cannot do them.
static func read_into(stats: ActorStats, data: Dictionary, where: String, check: DataCheck) -> void:
	if data.has("blow"):
		stats.blow = read_blow(data["blow"], where, check)
	if data.has("quick"):
		stats.quick = read_quick(data["quick"], where, check)
	if data.has("heavy"):
		stats.heavy = read_heavy(data["heavy"], where, check)
	if data.has("abilities"):
		_read_named(stats, check.list(data, "abilities", where), where, check)


static func _read_named(stats: ActorStats, names: Array, where: String, check: DataCheck) -> void:
	var abilities := stats.abilities.duplicate()
	for name: Variant in names:
		var found := AbilityBook.find(str(name))
		if found == null:
			check.fail(where, "no ability is named '%s'" % name)
		else:
			abilities.append(found)
	stats.abilities = abilities


## The names of those that have no key of their own.
static func named(stats: ActorStats) -> Array:
	var found: Array = []
	for each: CommandAbility in stats.commands():
		if not CommandRules.MISSING.has(each.command_name()):
			found.append(each.command_name())
	return found


## A blow is an attack that only hits: it has no target to aim an arrow or a heal at.
static func read_blow(value: Variant, where: String, check: DataCheck) -> AttackStats:
	var blow := ActorData.read_attack(value, where, "blow", check)
	if blow.arrow_speed > 0.0 or blow.directions > 0 or blow.arc_degrees > 0:
		check.fail(where, "'blow' has no 'arrow_speed', no 'directions' and no 'arc_degrees'")
	return blow


## It hits at once, in an arc or in a line.
static func read_quick(value: Variant, where: String, check: DataCheck) -> AttackStats:
	var quick := ActorData.read_attack(value, where, "quick", check)
	var flies := quick.arrow_speed > 0.0 or quick.burst_radius > 0.0
	if flies or quick.directions > 0 or quick.prepare_ticks > 0:
		check.fail(where, "'quick' hits at once and has no arrow, burst or 'directions'")
	if (quick.arc_degrees > 0) == (quick.line_width > 0.0):
		check.fail(where, "'quick' needs one of 'arc_degrees' and 'line_width'")
	return quick


## A line that hits at once when it is let go.
static func read_heavy(value: Variant, where: String, check: DataCheck) -> AttackStats:
	var heavy := ActorData.read_attack(value, where, "heavy", check)
	var flies := heavy.arrow_speed > 0.0 or heavy.burst_radius > 0.0 or heavy.arc_degrees > 0
	if flies or heavy.directions > 0 or heavy.prepare_ticks > 0:
		check.fail(where, "'heavy' is a line: no arrow, burst, arc or 'directions'")
	if heavy.hold_ticks <= 0 or heavy.line_width <= 0.0:
		check.fail(where, "'heavy' needs 'hold_ticks' and 'line_width'")
	return heavy


## Only a quick and a charged one have a line or push.
static func read_shape(
	attack: AttackStats, data: Dictionary, where: String, name: String, check: DataCheck
) -> void:
	attack.line_width = check.number(data, "line_width", where)
	attack.push = check.number(data, "push", where)
	attack.push_health = check.integer(data, "push_health", where)
	attack.hold_ticks = check.integer(data, "hold_ticks", where)
	if name not in ["quick", "heavy"] and (attack.line_width > 0.0 or attack.push > 0.0):
		check.fail(where, "'line_width' and 'push' are only in 'quick' and 'heavy'")
	if name != "heavy" and (attack.hold_ticks > 0 or attack.push_health > 0):
		check.fail(where, "'hold_ticks' and 'push_health' are only in 'heavy'")


## Left out at 0, as the other keys of an attack are.
static func write_shape(attack: AttackStats, data: Dictionary) -> void:
	if attack.line_width > 0.0:
		data["line_width"] = attack.line_width
	if attack.push > 0.0:
		data["push"] = attack.push
	if attack.push_health > 0:
		data["push_health"] = attack.push_health
	if attack.hold_ticks > 0:
		data["hold_ticks"] = attack.hold_ticks
