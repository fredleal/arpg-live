extends Node3D
## One hero in the room: click or tap the floor, or use the keys or a stick.

const STATS: ActorStats = preload("res://features/hero/hero.tres")

@onready var _world: World = $World
@onready var _room: Room = $Room
@onready var _hero: Hero = $Hero
@onready var _marker: DestinationMarker = $DestinationMarker
@onready var _orders: HeroOrders = $HeroOrders
@onready var _camera: IsoCamera = $IsoCamera


func _ready() -> void:
	_world.start(_room.bounds)
	var id := _world.simulation.add_actor(_hero_stats(), _room.bounds.get_center())
	_hero.follow(_world, id)
	_marker.follow(_world, id)
	_orders.world = _world
	_orders.actor_id = id
	_camera.target = _hero


## For a scene with another hero.
func _hero_stats() -> ActorStats:
	return STATS
