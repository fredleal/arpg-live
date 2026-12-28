class_name RainSkill
extends AreaSkill
## Arrows that fall on a place for a while and hurt, again and again, every enemy there
## (ADR 0066). The attack has the damage of each fall.

## Ticks the arrows fall for, and from one fall to the next.
@export var lasting_ticks: int
@export var every_ticks: int


func cast(simulation: Simulation, user: SimActor, at: Vector2) -> void:
	var zone := ZoneRules.add(simulation, Zone.Kind.RAIN, user.id, at, lasting_ticks)
	zone.attack = attack
	zone.radius = attack.burst_radius
	zone.every = every_ticks
	var event := SimEvent.new(SimEvent.Kind.RAIN, user.id)
	event.at = at
	simulation.events.append(event)
