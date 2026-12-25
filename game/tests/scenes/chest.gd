extends "res://features/dungeon/dungeon_game.gd"
## A shut chest in a dungeon, with the hero next to it: the text says how many enemies of the room
## are left. It starts paused: press anything to fight them, then open the chest.

## A seed whose dungeon has a chest.
const CHEST_SEED := 3


func _ready() -> void:
	super()
	start(CHEST_SEED)
	var simulation := _world.simulation
	var chest: Chest = simulation.chests[0]
	var hero := simulation.actor(_hero_id)
	hero.position = simulation.inside_bounds(chest.position + Vector2(0, 1))
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false
