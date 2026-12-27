class_name NovaSkill
extends CommandAbility
## A skill that hits every enemy around its user at once (ADR 0061): a stand-in until the classes
## bring their own. With `kills` it has no clock and fills with defeated enemies instead.

## Its name in commands and in data.
@export var title: String
@export var attack: AttackStats
## Defeated enemies that fill it. 0 has a cooldown instead.
@export var kills: int


func command_name() -> String:
	return title


func kills_to_fill() -> int:
	return kills


func aim_reach(user: SimActor) -> float:
	return user.reach(attack)


func full_wait(user: SimActor) -> int:
	return user.cooldown_of(attack)


func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	if is_busy(simulation, user) or user.filled < kills:
		return CommandRules.SKILL_NOT_READY
	return super(simulation, user, command)


func use(simulation: Simulation, user: SimActor, _command: SimCommand) -> void:
	if kills > 0:
		user.filled = 0
	else:
		user.ready_at[title] = simulation.tick_count + full_wait(user)
	simulation.events.append(SimEvent.new(SimEvent.Kind.BLOW, user.id))
	var targets := BlowRules.enemies_near(simulation, user, user.position, user.reach(attack))
	BlowRules.finish_on(simulation, user, attack, targets)
