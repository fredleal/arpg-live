extends "res://tests/scenes/surround.gd"
## The sword against five enemies. It opens paused on a swing, with its arc in view: tap an enemy
## to attack it, or the floor to walk.

const SWORD: Weapon = preload("res://features/weapons/sword.tres")


func _ready() -> void:
	super()
	_world.paused = false
	var enemies := _world.simulation.targets_of(_hero_id)
	var from := _world.simulation.actor(_hero_id).position
	_world.send(SimCommand.attack(_hero_id, PowerUpRules.nearest(enemies, from, []).id))
	while not _swung():
		_world.step()
	_world.paused = true


func _before_opening() -> void:
	var hero := _world.simulation.actor(_hero_id)
	var stats: ActorStats = hero.stats.duplicate()
	SWORD.arm(stats)
	hero.stats = stats
	hero.attack = stats.attack


func _swung() -> bool:
	return _world.simulation.events.any(
		func(event: SimEvent) -> bool: return event.kind == SimEvent.Kind.SWING
	)
