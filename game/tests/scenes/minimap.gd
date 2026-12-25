extends "res://tests/scenes/dungeon_walk.gd"
## The dungeon partly explored: the hero, who cannot be hurt here, has walked until the exit showed
## on the small map. The scene is paused there. Tap to go on.

## Two minutes. It stops the walk if the exit never shows.
const MAX_WAY_TICKS := 7200
## Ticks after the exit shows, so that some floor around it shows too.
const TICKS_AFTER_SEEN := 60


func _ready() -> void:
	# Before the run starts, so that it obeys the command and records it.
	_world.allows_developer = true
	super()
	var exit := _minimap.exit
	var tile := _shown.floor_map.floor_tile_at(exit)
	_world.send(SimCommand.invincible(_hero_id, true))
	_orders.move_to(exit)
	for tick in MAX_WAY_TICKS:
		if _minimap.seen.has(tile):
			break
		_walk_one_tick()
	for tick in TICKS_AFTER_SEEN:
		_walk_one_tick()
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		_world.paused = false


func _walk_one_tick() -> void:
	_world.step()
	_minimap.refresh()
