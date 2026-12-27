extends "res://features/dungeon/dungeon_game.gd"
## A fight in the dungeon: the hero walks to the nearest enemy, and the scene pauses soon after the
## first hit, on whoever it lands. Tap to go on.

## One minute. It stops the search if nobody is ever hit.
const MAX_WAY_TICKS := 3600
## Ticks after the first hit, so that the fight is under way.
const TICKS_AFTER_HIT := 12


func _ready() -> void:
	super()
	_orders.attack(_nearest_enemy().id)
	for tick in MAX_WAY_TICKS:
		if _world.simulation.actors().any(_is_hurt):
			break
		_world.step()
	for tick in TICKS_AFTER_HIT:
		_world.step()
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false


func _nearest_enemy() -> SimActor:
	var hero := _world.simulation.actor(_hero_id)
	var targets := _world.simulation.targets_of(_hero_id)
	var nearest := targets[0]
	for each: SimActor in targets:
		var distance := hero.position.distance_squared_to(each.position)
		if distance < hero.position.distance_squared_to(nearest.position):
			nearest = each
	return nearest


func _is_hurt(actor: SimActor) -> bool:
	return actor.health.current < actor.health.maximum
