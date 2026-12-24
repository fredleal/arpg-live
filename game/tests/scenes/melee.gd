extends Node3D
## One hero and a fixed target: click or tap the target to walk to it and hit it until it dies.

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")

@export var target_stats: ActorStats

var _target_id: int

@onready var _world: World = $World
@onready var _room: Room = $Room
@onready var _hero: Hero = $Hero
@onready var _marker: DestinationMarker = $DestinationMarker
@onready var _orders: HeroOrders = $HeroOrders
@onready var _camera: IsoCamera = $IsoCamera
@onready var _effects: CombatEffects = $CombatEffects
@onready var _target: Node3D = $Target
@onready var _health: Label3D = $Target/Health


func _ready() -> void:
	_world.start(_room.bounds)
	var id := _world.simulation.add_actor(HERO_STATS, _room.bounds.get_center())
	var spot := Vector2(_target.position.x, _target.position.z)
	_target_id = _world.simulation.add_actor(target_stats, spot)
	_hero.follow(_world, id)
	_marker.follow(_world, id)
	_orders.world = _world
	_orders.actor_id = id
	_camera.target = _hero
	_effects.follow(_world)
	_effects.track(_target_id, _target)


func _process(_delta: float) -> void:
	var actor := _world.simulation.actor(_target_id)
	BodyView.show_actor(_target, actor)
	var health := actor.health
	_health.text = "%d / %d" % [health.current, health.maximum]
