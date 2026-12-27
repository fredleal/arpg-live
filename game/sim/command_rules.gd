class_name CommandRules
extends RefCounted
## Pure rules that decide whether the simulation ignores a command, and why.

const UNKNOWN_ACTOR := "unknown actor"
const DEAD_ACTOR := "dead actor"
const UNKNOWN_TARGET := "unknown target"
const DEAD_TARGET := "dead target"
const OWN_TARGET := "own target"
const FRIENDLY_TARGET := "friendly target"
const HELD := "held"
const BLIND := "blind"
const CHOOSING := "choosing a power-up"
const NOT_OFFERED := "not offered"
const NO_ATTACK := "no attack"
const DEVELOPER_OFF := "developer commands off"
const NO_PICKUP := "no pickup"
const UNKNOWN_ITEM := "unknown item"
const NO_DASH := "no dash"
const DASH_NOT_READY := "dash not ready"
const NO_BLOW := "no blow"
const BLOW_NOT_READY := "blow not ready"
const NO_AIM := "no aim"
const NO_QUICK := "no quick ability"
const QUICK_NOT_READY := "quick ability not ready"
const UNKNOWN_CHEST := "unknown chest"
const OPEN_CHEST := "open chest"
const NO_POTION := "no potion"
const FULL_HEALTH := "full health"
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
	UNKNOWN_CHEST,
	OPEN_CHEST,
	NO_POTION,
	FULL_HEALTH,
	NO_BLOW,
	BLOW_NOT_READY,
	FRIENDLY_TARGET,
	HELD,
	BLIND,
	CHOOSING,
	NOT_OFFERED,
	NO_AIM,
	NO_QUICK,
	QUICK_NOT_READY,
]


## The reason to ignore the command, or an empty text when the simulation obeys it.
static func why_ignored(simulation: Simulation, command: SimCommand) -> String:
	if command.kind == SimCommand.Kind.CHOOSE or PowerUpRules.is_waiting(simulation):
		return PowerUpRules.why_ignored(simulation, command)
	var played := [SimCommand.Kind.ORDER, SimCommand.Kind.DASH, SimCommand.Kind.DRINK]
	if command.kind not in played + [SimCommand.Kind.BLOW, SimCommand.Kind.QUICK]:
		if not simulation.allows_developer:
			return DEVELOPER_OFF
		if command.kind == SimCommand.Kind.ADD_ACTOR:
			return ""
	var subject := simulation.actor(command.actor)
	if subject == null or subject.health.is_dead():
		return UNKNOWN_ACTOR if subject == null else DEAD_ACTOR
	if command.kind == SimCommand.Kind.DRINK:
		return _why_no_drink(subject)
	return _why_no_order(simulation, subject, command)


static func _why_no_order(simulation: Simulation, subject: SimActor, command: SimCommand) -> String:
	if command.kind != SimCommand.Kind.ORDER:
		var unable := _why_unable(simulation, subject, command.kind)
		return unable if unable else _why_no_skill(simulation, subject, command)
	if command.order == SimActor.Order.ATTACK:
		return _why_no_attack(simulation, subject, command.target)
	if command.order == SimActor.Order.TAKE:
		return _why_no_take(simulation, subject, command.target)
	if command.order == SimActor.Order.OPEN:
		return _why_no_open(simulation, subject, command.target)
	return ""


## What a reaction keeps an actor from: dashing and striking while held, striking while blind.
static func _why_unable(simulation: Simulation, subject: SimActor, kind: SimCommand.Kind) -> String:
	# A developer command is obeyed, whatever the actor is in.
	var strikes := kind == SimCommand.Kind.BLOW or kind == SimCommand.Kind.QUICK
	if kind != SimCommand.Kind.DASH and not strikes:
		return ""
	if ElementRules.is_held(simulation, subject):
		return HELD
	var blinded := strikes and ElementRules.is_blind(simulation, subject)
	return BLIND if blinded else ""


## A developer command has no reason here.
static func _why_no_skill(simulation: Simulation, subject: SimActor, command: SimCommand) -> String:
	var kind := command.kind
	if kind == SimCommand.Kind.DASH:
		return _why_no_dash(simulation, subject)
	if kind == SimCommand.Kind.DRINK:
		return _why_no_drink(subject)
	if kind == SimCommand.Kind.QUICK:
		return _why_no_quick(simulation, subject)
	return _why_no_blow(simulation, subject, command) if kind == SimCommand.Kind.BLOW else ""


static func _why_no_drink(drinker: SimActor) -> String:
	if drinker.potions == 0:
		return NO_POTION
	return FULL_HEALTH if drinker.health.current == drinker.health.maximum else ""


static func _why_no_dash(simulation: Simulation, dasher: SimActor) -> String:
	if dasher.stats.dash == null:
		return NO_DASH
	var last := dasher.dash
	var tick := simulation.tick_count
	if last != null and (dasher.is_dashing(tick) or tick < last.ready):
		return DASH_NOT_READY
	return ""


static func _why_no_blow(simulation: Simulation, striker: SimActor, command: SimCommand) -> String:
	if striker.stats.blow == null:
		return NO_BLOW
	var tick := simulation.tick_count
	var busy := striker.blow_strike != 0 or striker.is_dashing(tick)
	if busy or tick < striker.blow_ready:
		return BLOW_NOT_READY
	if not SpellRules.is_spell(striker.stats.blow):
		return ""
	return NO_AIM if SpellRules.aim(simulation, striker, command) == Vector2.INF else ""


static func _why_no_quick(simulation: Simulation, striker: SimActor) -> String:
	if striker.stats.quick == null:
		return NO_QUICK
	var tick := simulation.tick_count
	var busy := striker.blow_strike != 0 or striker.is_dashing(tick)
	if busy or tick < striker.quick_ready:
		return QUICK_NOT_READY
	return NO_AIM if QuickRules.aim(simulation, striker) == Vector2.ZERO else ""


## A guarded chest is no reason: the actor walks there and finds it shut.
static func _why_no_open(simulation: Simulation, opener: SimActor, chest_id: int) -> String:
	if not opener.stats.picks_up:
		return NO_PICKUP
	var chest := ChestRules.find(simulation, chest_id)
	if chest == null:
		return UNKNOWN_CHEST
	return OPEN_CHEST if chest.opened else ""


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
	if target == attacker:
		return OWN_TARGET
	return DEAD_TARGET if target.health.is_dead() else FRIENDLY_TARGET
