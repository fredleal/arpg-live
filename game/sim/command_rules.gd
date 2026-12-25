class_name CommandRules
extends RefCounted
## Pure rules that decide whether the simulation ignores a command, and why.

const UNKNOWN_ACTOR := "unknown actor"
const DEAD_ACTOR := "dead actor"
const UNKNOWN_TARGET := "unknown target"
const DEAD_TARGET := "dead target"
const OWN_TARGET := "own target"
const NO_ATTACK := "no attack"
const DEVELOPER_OFF := "developer commands off"
const NO_PICKUP := "no pickup"
const UNKNOWN_ITEM := "unknown item"
const NO_DASH := "no dash"
const DASH_NOT_READY := "dash not ready"
const REASONS: Array[String] = [
	UNKNOWN_ACTOR,
	DEAD_ACTOR,
	UNKNOWN_TARGET,
	DEAD_TARGET,
	OWN_TARGET,
	NO_ATTACK,
	DEVELOPER_OFF,
	NO_PICKUP,
	UNKNOWN_ITEM,
	NO_DASH,
	DASH_NOT_READY,
]


## The reason to ignore the command, or an empty text when the simulation obeys it.
static func why_ignored(simulation: Simulation, command: SimCommand) -> String:
	if command.kind not in [SimCommand.Kind.ORDER, SimCommand.Kind.DASH]:
		if not simulation.allows_developer:
			return DEVELOPER_OFF
		if command.kind == SimCommand.Kind.ADD_ACTOR:
			return ""
	var subject := simulation.actor(command.actor)
	if subject == null:
		return UNKNOWN_ACTOR
	if subject.health.is_dead():
		return DEAD_ACTOR
	return _why_no_order(simulation, subject, command)


static func _why_no_order(simulation: Simulation, subject: SimActor, command: SimCommand) -> String:
	if command.kind == SimCommand.Kind.DASH:
		return _why_no_dash(simulation, subject)
	if command.kind != SimCommand.Kind.ORDER:
		return ""
	if command.order == SimActor.Order.ATTACK:
		return _why_no_attack(simulation, subject, command.target)
	if command.order == SimActor.Order.TAKE:
		return _why_no_take(simulation, subject, command.target)
	return ""


static func _why_no_dash(simulation: Simulation, dasher: SimActor) -> String:
	if dasher.stats.dash == null:
		return NO_DASH
	var last := dasher.dash
	var tick := simulation.tick_count
	if last != null and (dasher.is_dashing(tick) or tick < last.ready):
		return DASH_NOT_READY
	return ""


static func _why_no_take(simulation: Simulation, taker: SimActor, item_id: int) -> String:
	if not taker.stats.picks_up:
		return NO_PICKUP
	return "" if Loot.find(simulation, item_id) != null else UNKNOWN_ITEM


## `targets_of` alone decides who can be attacked. The rest only names why it said no.
static func _why_no_attack(simulation: Simulation, attacker: SimActor, id: int) -> String:
	if not attacker.stats.has_attack():
		return NO_ATTACK
	var target := simulation.actor(id)
	if simulation.targets_of(attacker.id).has(target):
		return ""
	if target == null:
		return UNKNOWN_TARGET
	return OWN_TARGET if target == attacker else DEAD_TARGET
