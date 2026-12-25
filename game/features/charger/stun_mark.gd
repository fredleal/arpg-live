class_name StunMark
extends Node3D
## Shows that an actor is stunned: stars that circle over its head. It only draws.

## Radians per tick.
const TURN := 0.12


func show_actor(actor: SimActor, tick: int) -> void:
	visible = actor.charge != null and actor.charge.phase == Charge.Phase.STUN
	rotation.y = tick * TURN
