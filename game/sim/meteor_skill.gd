class_name MeteorSkill
extends AreaSkill
## A meteor that falls a moment after it is called, on a place that is marked until then.

@export var fall_ticks: int


func cast(simulation: Simulation, user: SimActor, at: Vector2) -> void:
	var zone := ZoneRules.add(simulation, Zone.Kind.METEOR, user.id, at, fall_ticks)
	zone.attack = attack
	zone.radius = attack.burst_radius
	simulation.events.append(SimEvent.spell(user.id, SimEvent.Spell.METEOR, at))
