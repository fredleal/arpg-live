extends "res://tests/scenes/brute.gd"
## The hero with a companion against a group of enemies. It opens paused after the companion has
## acted: tap to go on. The key of the blow spends the shield that the healer builds.

const ENEMY: ActorStats = preload("res://features/enemy/enemy.tres")
const REACTIONS: ReactionTable = preload("res://features/elements/reactions.tres")
## Meters from the hero.
const OTHERS: Array[Vector2] = [Vector2(2.4, 1.0), Vector2(-1.0, -2.6)]
## Ticks the scene runs before it pauses: just after the second heal, so that there is a shield.
const COMPANION_TICKS := 100
## So weak that the hero lasts while the companion is tried out.
const WEAK_DAMAGE := 1

@export var companion: CompanionStats

var _weak: ActorStats


func _set_up(_enemy_id: int) -> void:
	var simulation := _world.simulation
	simulation.reactions = REACTIONS
	var hero := simulation.actor(_hero_id)
	CompanionRules.join(simulation, companion, hero.position + Vector2(-1.2, 0.6))
	for away: Vector2 in OTHERS:
		var id := simulation.add_actor(_stats(), hero.position + away)
		simulation.hunt(id, _hero_id)
		Enemy.add_to(self, _world, id)
	var view := CompanionView.new()
	add_child(view)
	view.follow(_world)


func _stats() -> ActorStats:
	if _weak == null:
		_weak = ENEMY.duplicate()
		_weak.attack = _weak.attack.duplicate()
		_weak.attack.damage = WEAK_DAMAGE
	return _weak


func _opening_ticks() -> int:
	return COMPANION_TICKS
