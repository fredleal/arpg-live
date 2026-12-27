class_name QuakeSkill
extends CommandAbility
## The earthquake: a hit on every enemy around that fills with defeated enemies. Weak ones are
## thrown away, the others are stunned.

## Its name in commands and in data.
@export var title: String
@export var attack: AttackStats
## Defeated enemies that fill it.
@export var kills: int
## An enemy with at most this much full health is weak.
@export var weak_health: int
## Meters a weak one is thrown.
@export var throw_meters: float
@export var stun: SkillStun


func command_name() -> String:
	return title


func kills_to_fill() -> int:
	return kills


func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	if is_busy(simulation, user) or user.filled < kills:
		return CommandRules.SKILL_NOT_READY
	return super(simulation, user, command)


## The weak ones are thrown before the hit, so that they also fall where they land.
func use(simulation: Simulation, user: SimActor, _command: SimCommand) -> void:
	user.filled = 0
	simulation.events.append(SimEvent.new(SimEvent.Kind.QUAKE, user.id))
	var reach := user.reach(attack)
	var targets := BlowRules.enemies_near(simulation, user, user.position, reach)
	for each: SimActor in targets:
		if each.stats.max_health <= weak_health:
			QuickRules.push_away(simulation, user, each, throw_meters)
	BlowRules.finish_on(simulation, user, attack, targets)
	for each: SimActor in targets:
		var dashes := each.is_dashing(simulation.tick_count)
		if not (dashes or each.health.is_dead()) and each.stats.max_health > weak_health:
			StunRules.stun(simulation, each, stun)
