extends "res://tests/scenes/dungeon_walk.gd"
## A fight in the dungeon: the hero walks to the nearest enemy, and the scene pauses soon after the
## first hit on the hero. Tap to go on.

## One minute. It stops the search if nothing ever hits the hero.
const MAX_WAY_TICKS := 3600
## Ticks after the first hit, so that the fight is under way.
const TICKS_AFTER_HIT := 45


func _ready() -> void:
	super()
	_orders.attack(_nearest_enemy().id)
	var health := _world.simulation.actor(_hero_id).health
	for tick in MAX_WAY_TICKS:
		if health.current < health.maximum:
			break
		_world.step()
	for tick in TICKS_AFTER_HIT:
		_world.step()
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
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
