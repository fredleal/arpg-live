class_name UseCount
extends RefCounted
## Counts the skills the hero used in a run: a wait that grew, or a charge of kills that was spent.

var uses := 0

var _hero_id: int
## The wait of each ability and the charge of the hero after the last tick.
var _ready_at := {}
var _filled := 0


func _init(hero_id: int) -> void:
	_hero_id = hero_id


## Call it after each tick. The first tick of a floor starts again.
func add_tick(simulation: Simulation) -> void:
	var hero := simulation.actor(_hero_id)
	if simulation.tick_count == 1:
		_ready_at = {}
		_filled = 0
	uses += SkillRules.used_since(hero, _ready_at, _filled).size()
	_ready_at = hero.ready_at.duplicate()
	_filled = hero.filled
