class_name FillingSkill
extends CommandAbility
## A skill that can fill with defeated enemies instead of waiting on a clock (`SkillRules`). A use
## of a filled one starts it from empty.

## Its name in commands and in data.
@export var title: String
## Defeated enemies that fill it. 0 has a cooldown instead.
@export var kills: int


func command_name() -> String:
	return title


func kills_to_fill() -> int:
	return kills


func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	if is_busy(simulation, user) or user.filled < kills:
		return CommandRules.SKILL_NOT_READY
	return super(simulation, user, command)
