class_name SkillRules
extends RefCounted
## What the skills of the bar get from the fight (ADR 0061): time off their cooldowns for each
## swing that lands, and a charge for each defeated enemy.


## A hit of `used` landed. Only one of the basic attack counts, and only once on a tick, so that a
## swing that hits many counts once.
static func refund(simulation: Simulation, user: SimActor, used: AttackStats) -> void:
	var off := user.stats.hit_refund_ticks
	if off == 0 or used != user.attack or user.refunded_tick == simulation.tick_count:
		return
	user.refunded_tick = simulation.tick_count
	for skill: CommandAbility in user.stats.skills:
		var name := skill.command_name()
		if user.ready_at.get(name, 0) > simulation.tick_count:
			user.ready_at[name] -= off


## The skills that `user` used since it had the waits `ready_at` and the charge `filled`: a wait
## grew, or a charge of kills was spent (`CommandAbility.spend`).
static func used_since(user: SimActor, ready_at: Dictionary, filled: int) -> Array[String]:
	var used: Array[String] = []
	for skill: CommandAbility in user.stats.skills:
		var name := skill.command_name()
		var waits: int = user.ready_at.get(name, 0)
		var emptied := skill.kills_to_fill() > 0 and user.filled < filled
		if waits > ready_at.get(name, 0) or emptied:
			used.append(name)
	return used


## `dead` fills the charge of everyone with a skill that it was no friend of.
static func count_defeat(simulation: Simulation, dead: SimActor) -> void:
	for each: SimActor in simulation.near.living:
		if not each.stats.skills.is_empty() and not AttackRules.same_side(each, dead):
			_fill(simulation, each)


static func _fill(simulation: Simulation, user: SimActor) -> void:
	for skill: CommandAbility in user.stats.skills:
		var needed := skill.kills_to_fill()
		if user.filled < needed:
			user.filled += 1
			if user.filled == needed:
				simulation.events.append(SimEvent.new(SimEvent.Kind.FULL, user.id))
