class_name HeroOrders
extends Node
## What a player can ask of the hero. Any input, such as a pointer or a gamepad, calls this.

var world: World
var actor_id: int


func move_to(point: Vector2) -> void:
	world.send(SimCommand.move(actor_id, point))


func attack(target_id: int) -> void:
	world.send(SimCommand.attack(actor_id, target_id))


## The actors the hero can attack now.
func targets() -> Array[SimActor]:
	return world.simulation.targets_of(actor_id)
