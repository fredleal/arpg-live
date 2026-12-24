class_name SimActor
extends RefCounted
## One actor of the simulation and the order it is following.

enum Order { NONE, MOVE }

var id: int
## On the ground plane, in meters: x and y are the world's x and z.
var position: Vector2
var stats: ActorStats
var health: Health
var order := Order.NONE
## Destination of a move order.
var order_point: Vector2


func _init(actor_id: int, actor_stats: ActorStats, start: Vector2) -> void:
	id = actor_id
	stats = actor_stats
	position = start
	health = Health.new(stats.max_health)
