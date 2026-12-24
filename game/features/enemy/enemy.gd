class_name Enemy
extends Node3D
## Draws one enemy: it copies the position of its actor and decides nothing.

@export var world: World

## Set by the scene that adds the actor to the simulation.
var actor_id: int


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var actor := world.simulation.actor(actor_id)
	if actor:
		position = Vector3(actor.position.x, 0, actor.position.y)
