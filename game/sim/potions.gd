class_name Potions
extends RefCounted
## The rules of potions: how many an actor carries and what drinking one does.


## Returns whether the actor took it: not when it already carries the most allowed.
static func take(actor: SimActor, potion: Item) -> bool:
	if actor.potions >= potion.carry:
		return false
	actor.potion = potion
	actor.potions += 1
	return true


## One entry for each potion that the actor carries.
static func carried(actor: SimActor) -> Array[Item]:
	var found: Array[Item] = []
	for index in actor.potions:
		found.append(actor.potion)
	return found


## Whether the command is a drink, which it then obeys (`CommandRules` allowed it).
static func obeys(simulation: Simulation, command: SimCommand) -> bool:
	if command.kind != SimCommand.Kind.DRINK:
		return false
	var drinker := simulation.actor(command.actor)
	drinker.potions -= 1
	drinker.health.heal(drinker.potion.heals)
	return true
