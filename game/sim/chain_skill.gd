class_name ChainSkill
extends CommandAbility
## The first skill of the warrior (ADR 0064): a chain thrown at a group that pulls it in front of
## the user (`ChainRules`).

## How far the chain is thrown, its cooldown, and as `burst_radius` how far around its end it pulls.
@export var attack: AttackStats
## Meters in front of the user that the pulled ones come to.
@export var pull_to: float
## With more full health than this an enemy is heavy, and comes only part of the way.
@export var heavy_health: int
## Percent of the way that a heavy one comes.
@export var heavy_percent: int
## The stun of whoever is caught, or null for none.
@export var stun: SkillStun


func command_name() -> String:
	return "chain"


func aim_reach(user: SimActor) -> float:
	return user.reach(attack)


func full_wait(user: SimActor) -> int:
	return user.cooldown_of(attack)


func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	if is_busy(simulation, user):
		return CommandRules.SKILL_NOT_READY
	if not command.aimed and SpellRules.best_point(simulation, user, attack) == Vector2.INF:
		return CommandRules.NO_AIM
	return super(simulation, user, command)


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	user.ready_at[command_name()] = simulation.tick_count + full_wait(user)
	ChainRules.throw(simulation, user, self, command)
