## A test ability (ADR 0046): the actor walks straight away from its prey.
extends Ability

## Meters ahead of it that it walks to.
@export var meters: float


func decide(simulation: Simulation, hunter: SimActor, prey: SimActor) -> void:
	var away := prey.position.direction_to(hunter.position)
	hunter.order = SimActor.Order.MOVE
	hunter.order_point = simulation.inside_bounds(hunter.position + away * meters)
