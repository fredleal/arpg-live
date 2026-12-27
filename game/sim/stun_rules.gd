class_name StunRules
extends RefCounted
## The stun of a skill: the same hold as a stun of a reaction, also in a run without elements.


static func stun(simulation: Simulation, target: SimActor, used: SkillStun) -> void:
	var tick := simulation.tick_count
	var ticks := used.ticks
	if target.stats.volley != null:
		if tick < target.elements.stun_free_at:
			return
		ticks = mini(ticks, used.boss_ticks)
		target.elements.stun_free_at = tick + used.boss_pause_ticks
	target.elements.shocked_until = maxi(target.elements.shocked_until, tick + ticks)
	ElementRules.seize(simulation, target)
