extends "res://features/dungeon/dungeon_game.gd"
## The bell (issue #358): a run with the event forced, whose hero, who cannot be hurt here, starts
## in the room where the bell waits, so that it rings at once.

const SEED := 4


func _ready() -> void:
	address_query = "?event=bell"
	super()
	start(SEED)
	var simulation := _world.simulation
	var hero := simulation.actor(_hero_id)
	hero.position = simulation.inside_bounds(simulation.run_events.rooms[0].get_center())
	hero.invincible = true
