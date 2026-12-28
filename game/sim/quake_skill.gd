class_name QuakeSkill
extends TitledSkill
## The earthquake: a hit on every enemy around that fills with defeated enemies. Weak ones are
## thrown away, the others are stunned. The `push_health` of its attack tells who is weak.

@export var stun: SkillStun


## It is always around the user.
func aim_reach(_user: SimActor) -> float:
	return 0.0


## The weak ones are thrown before the hit, so that they also fall where they land.
func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	super(simulation, user, command)
	simulation.events.append(SimEvent.new(SimEvent.Kind.QUAKE, user.id))
	var reach := user.reach(attack)
	var targets := BlowRules.enemies_near(simulation, user, user.position, reach)
	for each: SimActor in targets:
		QuickRules.push_weak(simulation, user, each, attack)
	BlowRules.finish_on(simulation, user, attack, targets)
	for each: SimActor in targets:
		var dashes := each.is_dashing(simulation.tick_count)
		if not (dashes or each.health.is_dead()) and each.stats.max_health > attack.push_health:
			StunRules.stun(simulation, each, stun)
