class_name RainRules
extends RefCounted
## One tick of every rain of arrows. It ends with its time, or with whoever called it.


static func fall(simulation: Simulation) -> void:
	for each: SimActor in simulation.near.living.duplicate():
		if each.rain != null:
			_step(simulation, each)


static func _step(simulation: Simulation, caller: SimActor) -> void:
	var rain := caller.rain
	var skill := rain.skill
	var elapsed := simulation.tick_count - rain.since
	if elapsed > 0 and elapsed % skill.every_ticks == 0:
		var foes := BlowRules.enemies_near(simulation, caller, rain.at, skill.radius)
		for target: SimActor in foes:
			if not target.is_dashing(simulation.tick_count):
				StrikeRules.damage(simulation, caller, target, skill.attack)
	if simulation.tick_count >= rain.until:
		caller.rain = null
