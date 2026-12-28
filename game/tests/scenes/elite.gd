extends "res://features/dungeon/dungeon_game.gd"
## The elite of the first floor (#391) in its room, as the warrior meets it. The scene pauses
## once both have begun to fight. Tap to go on.

const SEED := 3
const FLOOR := 1
## Meters from the elite to where the hero arrives.
const APART := 3.0
## Ticks of the fight that are shown.
const TICKS := 45


func _ready() -> void:
	super()
	start(SEED, FLOOR)
	var elite := _elite()
	_world.allows_developer = true
	_world.send(SimCommand.invincible(_hero_id, true))
	_world.send(SimCommand.teleport(_hero_id, elite.position + Vector2(APART, APART)))
	_world.step()
	_world.send(SimCommand.attack(_hero_id, elite.id))
	for tick in TICKS:
		_world.step()
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false


func _elite() -> SimActor:
	var targets := _world.simulation.targets_of(_hero_id)
	for each: SimActor in targets:
		if each.stats.mark != null:
			return each
	return targets[0]
