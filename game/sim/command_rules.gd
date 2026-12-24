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
const REASONS: Array[String] = [
	UNKNOWN_ACTOR,
	DEAD_ACTOR,
	UNKNOWN_TARGET,
	DEAD_TARGET,
	OWN_TARGET,
	NO_ATTACK,
	DEVELOPER_OFF,
]


## The reason to ignore the command, or an empty text when the simulation obeys it.
static func why_ignored(simulation: Simulation, command: SimCommand) -> String:
	if command.kind != SimCommand.Kind.ORDER:
		if not simulation.allows_developer:
			return DEVELOPER_OFF
		if command.kind == SimCommand.Kind.ADD_ACTOR:
			return ""
	var subject := simulation.actor(command.actor)
	if subject == null:
		return UNKNOWN_ACTOR
	if subject.health.is_dead():
		return DEAD_ACTOR
	if command.kind == SimCommand.Kind.ORDER and command.order == SimActor.Order.ATTACK:
		return _why_no_attack(simulation, subject, command.target)
	return ""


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
