extends "res://tests/scenes/hero.gd"
## The hero scene with a fixed target: click or tap it to walk to it and hit it until it dies.

@export var target_stats: ActorStats

@onready var _effects: CombatEffects = $CombatEffects
@onready var _target: Node3D = $Target
@onready var _health: HealthLabel = $Target/Health


func _ready() -> void:
	super()
	var spot := Vector2(_target.position.x, _target.position.z)
	var target_id := _world.simulation.add_actor(target_stats, spot)
	_effects.follow(_world)
	_effects.track(target_id, _target)
	_health.follow(_world, target_id)
