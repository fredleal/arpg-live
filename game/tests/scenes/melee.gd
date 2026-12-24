extends "res://tests/scenes/hero.gd"
## The hero scene with a fixed target: click or tap it to walk there and hit it until it dies.

@export var target_stats: ActorStats

var _target_id: int

@onready var _effects: CombatEffects = $CombatEffects
@onready var _target: Node3D = $Target


func _ready() -> void:
	super()
	_target_id = TargetView.add(_world, target_stats, _target)
	_effects.follow(_world)
	_effects.track(_target_id, _target)


func _process(_delta: float) -> void:
	TargetView.refresh(_world, _target_id, _target)
