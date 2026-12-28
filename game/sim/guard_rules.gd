class_name GuardRules
extends RefCounted
## A parry: while its guard is up, no hit from the front half gets through. The first one it stops
## stuns the enemies around and brings the skill back sooner.


## Whether the guard of `target` stops a hit that comes from `from`.
static func blocks(simulation: Simulation, target: SimActor, from: Vector2) -> bool:
	var guard := target.guard
	if guard == null or simulation.tick_count > guard.end:
		return false
	if (from - target.position).dot(guard.way) < 0.0:
		return false
	guard.struck = true
	return true


## The answers to what was parried in this tick. They wait until all have acted, so that no one is
## stunned in the middle of its own hit.
static func settle(simulation: Simulation) -> void:
	for each: SimActor in simulation.near.living:
		if each.guard == null or not each.guard.struck:
			continue
		each.guard.struck = false
		if not each.guard.spent:
			each.guard.spent = true
			_answer(simulation, each)


static func _answer(simulation: Simulation, parrier: SimActor) -> void:
	var skill := parrier.guard.skill
	simulation.events.append(SimEvent.new(SimEvent.Kind.PARRY, parrier.id))
	var at := parrier.position
	for foe: SimActor in BlowRules.enemies_near(simulation, parrier, at, skill.stun_reach):
		StunRules.stun(simulation, foe, skill.stun)
	var back := roundi(skill.full_wait(parrier) * skill.refund_percent / 100.0)
	parrier.ready_at[skill.command_name()] -= back
