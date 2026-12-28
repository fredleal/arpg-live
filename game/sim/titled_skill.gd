class_name TitledSkill
extends CommandAbility
## A skill of the bar with a name of its own and one attack for its numbers. With `kills` it has no
## clock and fills with defeated enemies instead (ADR 0061).

## Its name in commands and in data.
@export var title: String
## Its damage, cooldown and, as `reach`, how far it can be aimed.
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
	if lacks_charge(simulation, user):
		return CommandRules.SKILL_NOT_READY
	return super(simulation, user, command)


func use(simulation: Simulation, user: SimActor, _command: SimCommand) -> void:
	spend(simulation, user)
