class_name CommandAbility
extends Ability
## An ability that its actor uses on command (ADR 0059). A new one is a class that extends this one
## and a data file in `AbilityBook.FOLDERS` whose name is its `command_name`.

## The order in which abilities go on and are hashed: the dash, the quick one, the blow, the others.
const RANKS := 4


## Its name in commands and in data.
func command_name() -> String:
	return ""


## The place among `RANKS`.
func rank() -> int:
	return RANKS - 1


## Whether blindness keeps the actor from it, as it keeps it from a blow. A hold always does.
func strikes() -> bool:
	return true


## Defeated enemies that fill it, for one without a clock (`SkillRules`). 0 has a cooldown.
func kills_to_fill() -> int:
	return 0


## In meters. How far it looks for a group to aim at, or 0 for one that takes no aim.
func aim_reach(_user: SimActor) -> float:
	return 0.0


## Whether only the direction of an aim counts, and no group is looked for.
func goes_a_way() -> bool:
	return false


## Ticks from one use to the next, for the bar. 0 for one that fills instead.
func full_wait(_user: SimActor) -> int:
	return 0


## Whether a blow being prepared, a spin or a dash keeps the actor from using one that strikes.
static func is_busy(simulation: Simulation, user: SimActor) -> bool:
	var striking := user.blow_strike != 0 or user.spin_start != 0
	return striking or user.is_dashing(simulation.tick_count)


## Whether it may not strike now: it is busy, or has not filled with the defeats it needs.
func lacks_charge(simulation: Simulation, user: SimActor) -> bool:
	return is_busy(simulation, user) or user.filled < kills_to_fill()


## What a use costs: its charge, or without one the wait of its cooldown.
func spend(simulation: Simulation, user: SimActor) -> void:
	if kills_to_fill() > 0:
		user.filled = 0
	else:
		user.ready_at[command_name()] = simulation.tick_count + full_wait(user)


## Why a command that is otherwise fine is ignored, or an empty text when it is obeyed. Without
## state of its own an ability waits on `SimActor.ready_at`.
func why_ignored(simulation: Simulation, user: SimActor, _command: SimCommand) -> String:
	var ready: int = user.ready_at.get(command_name(), 0)
	var waits := simulation.tick_count < ready
	return CommandRules.SKILL_NOT_READY if waits else ""


## `why_ignored` has said yes.
func use(_simulation: Simulation, _user: SimActor, _command: SimCommand) -> void:
	pass


## One tick of a use under way. True when the actor does nothing else in it.
func goes_on(_simulation: Simulation, _user: SimActor) -> bool:
	return false


## What it adds to the state hash. Nothing while it has nothing under way or cooling down.
func hash_lines(simulation: Simulation, user: SimActor) -> String:
	var ready: int = user.ready_at.get(command_name(), 0)
	if simulation.tick_count >= ready:
		return ""
	return "ready %d %s %d\n" % [user.id, command_name(), ready]


## It is no way of hunting.
func acts() -> bool:
	return false
