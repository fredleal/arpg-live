class_name RewardRules
extends RefCounted
## A cleared room gives the hero some health back and offers a power-up (ADR 0054). Both wait until
## no enemy is after the hero, so that no choice stops a fight.


## One tick, after the rooms with waves. One room a tick, so that two get two offers.
static func step(simulation: Simulation) -> void:
	var rewards := simulation.rewards
	var hero := simulation.actor(Outcome.HERO)
	if rewards.heal_percent <= 0 or hero == null or hero.health.is_dead():
		return
	if PowerUpRules.is_waiting(simulation) or rewards.given >= cleared(simulation):
		return
	if is_fighting(simulation):
		return
	rewards.given += 1
	var healed := hero.health.heal(hero.health.maximum * rewards.heal_percent / 100)
	if healed > 0:
		simulation.events.append(SimEvent.new(SimEvent.Kind.HEAL, hero.id, hero.id, healed))
	PowerUpRules.offer(simulation)


## The line of `StateHash`. Nothing in a run without rewards, so that others keep their hash.
static func hashed(simulation: Simulation) -> String:
	if simulation.rewards.heal_percent <= 0:
		return ""
	return "rewarded %d\n" % simulation.rewards.given


## How many rooms have no enemy left.
static func cleared(simulation: Simulation) -> int:
	var dead := func(id: int) -> bool: return simulation.actor(id).health.is_dead()
	var count := 0
	for room: PackedInt32Array in simulation.rewards.rooms:
		count += int(Array(room).all(dead))
	for arena: Arena in simulation.waves.arenas:
		count += int(arena.stage == Arena.Stage.CLEARED)
	return count


## Whether a room is shut, or some enemy sees the hero or searches for it.
static func is_fighting(simulation: Simulation) -> bool:
	var shut := func(arena: Arena) -> bool: return arena.stage == Arena.Stage.SHUT
	var after := func(each: SimActor) -> bool: return each.memory != SimActor.Memory.NONE
	return simulation.waves.arenas.any(shut) or simulation.near.living.any(after)
