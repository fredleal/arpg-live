extends "res://tests/scenes/brute.gd"
## The hero against a brute with a healer behind it. It opens paused while the healer prepares: tap
## to go on, and choose whom to attack first.

const HEALER_STATS: ActorStats = preload("res://features/healer/healer.tres")
## Meters from the hero: farther than the healer keeps, with the brute in its reach.
const HEALER_AWAY := Vector2(-1.0, -5.0)
## Ticks the scene runs before it pauses: most of the preparation.
const HEALER_OPENING_TICKS := 44

var _healer_id: int


func _opening_ticks() -> int:
	return HEALER_OPENING_TICKS


func _set_up(enemy_id: int) -> void:
	var start := _room.bounds.get_center() + HEALER_AWAY
	_healer_id = _world.simulation.add_actor(HEALER_STATS, start)
	_world.simulation.hunt(_healer_id, _hero_id)
	Enemy.add_to(self, _world, _healer_id)
	_world.send(SimCommand.attack(_hero_id, enemy_id))
