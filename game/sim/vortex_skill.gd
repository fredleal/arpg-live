class_name VortexSkill
extends AreaSkill
## Pulls whoever is around a place to its centre (ADR 0065). It does no damage.

## Ticks the pull lasts.
@export var pull_ticks: int


func cast(simulation: Simulation, user: SimActor, at: Vector2) -> void:
	var zone := ZoneRules.add(simulation, Zone.Kind.VORTEX, user.id, at, pull_ticks)
	zone.radius = attack.burst_radius
	for each: SimActor in BlowRules.enemies_near(simulation, user, at, zone.radius):
		var share := boss_percent / 100.0 if each.stats.volley != null else 1.0
		zone.pulls[each.id] = each.position.distance_to(at) * share / pull_ticks
	simulation.events.append(SimEvent.spell(user.id, SimEvent.Spell.VORTEX, at))
