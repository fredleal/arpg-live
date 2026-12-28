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
const NO_SKILL := "no such ability"
const SKILL_NOT_READY := "ability not ready"
const LOCKED := "locked"
const NO_HEAVY := "no charged attack"
const HEAVY_NOT_READY := "charged attack not ready"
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
	NO_SKILL,
	SKILL_NOT_READY,
	LOCKED,
	NO_HEAVY,
	HEAVY_NOT_READY,
]
## Why an actor without the ability ignores its command; `NO_SKILL` for any other name.
const MISSING: Dictionary[String, String] = {
	"dash": NO_DASH, "blow": NO_BLOW, "quick": NO_QUICK, "heavy": NO_HEAVY
}

## The kinds that use an ability.
const USES: Array[SimCommand.Kind] = [SimCommand.Kind.USE, SimCommand.Kind.SKILL]


## The reason to ignore the command, or an empty text when the simulation obeys it.
static func why_ignored(simulation: Simulation, command: SimCommand) -> String:
	if command.kind == SimCommand.Kind.CHOOSE or PowerUpRules.is_waiting(simulation):
		return PowerUpRules.why_ignored(simulation, command)
	if command.kind not in [SimCommand.Kind.ORDER, SimCommand.Kind.DRINK] + USES:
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
	if command.kind in USES:
		return _why_no_use(simulation, subject, command)
	# A developer command is obeyed, whatever the actor is in.
	if command.kind != SimCommand.Kind.ORDER:
		return ""
	if command.order == SimActor.Order.ATTACK:
		return _why_no_attack(simulation, subject, command.target)
	if command.order == SimActor.Order.TAKE:
		return _why_no_take(simulation, subject, command.target)
	if command.order == SimActor.Order.OPEN:
		return _why_no_open(simulation, subject, command.target)
	return ""


## A reaction comes first: no ability while held, and none that strikes while blind.
static func _why_no_use(simulation: Simulation, subject: SimActor, command: SimCommand) -> String:
	if ElementRules.is_held(simulation, subject):
		return HELD
	var ability := subject.stats.used_by(command)
	if ability == null:
		return MISSING.get(command.skill, NO_SKILL)
	if subject.stats.skills.find(ability) >= subject.open_skills:
		return LOCKED
	if ability.strikes() and ElementRules.is_blind(simulation, subject):
		return BLIND
	return Item.skill_of(subject, ability).why_ignored(simulation, subject, command)


static func _why_no_drink(drinker: SimActor) -> String:
	if drinker.potions == 0:
		return NO_POTION
	return FULL_HEALTH if drinker.health.current == drinker.health.maximum else ""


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
