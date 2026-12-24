class_name DestinationMarker
extends MeshInstance3D
## Shows on the floor where one actor is walking to.

## Above the floor, so that they do not flicker into each other.
const LIFT := 0.05

var _world: World
var _actor_id: int


func _process(_delta: float) -> void:
	refresh()


func follow(world: World, actor_id: int) -> void:
	_world = world
	_actor_id = actor_id


func refresh() -> void:
	var actor := _world.simulation.actor(_actor_id) if _world else null
	visible = actor != null and actor.order == SimActor.Order.MOVE
	if visible:
		position = Vector3(actor.order_point.x, LIFT, actor.order_point.y)
