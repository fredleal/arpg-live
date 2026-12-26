extends "res://features/dungeon/dungeon_game.gd"
## One floor of a run, seen at its exit, with a hero who cannot be hurt here. It starts paused:
## press anything, then walk into an open exit to go down.

const SEED := 4
## Meters from the exit: outside of it, with its room in view.
const HERO_FROM_EXIT := Vector2(1.5, 1.5)

## The floor that is shown, from 1.
@export var floor_number := 1


func _ready() -> void:
	super()
	start(SEED, floor_number)
	var simulation := _world.simulation
	var at := simulation.exit_point + HERO_FROM_EXIT
	var hero := simulation.actor(_hero_id)
	hero.position = simulation.inside_bounds(at)
	hero.invincible = true
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false
