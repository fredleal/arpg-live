class_name StillCount
extends RefCounted
## For `trial_table.gd`: of the ticks in which an enemy is after the hero, in how many the hero did
## not move.

var fought := 0
var still := 0

var _at := Vector2.INF


## Call it after every tick.
func count(simulation: Simulation) -> void:
	var hero := simulation.actor(Outcome.HERO)
	var stood := hero.position == _at
	_at = hero.position
	for each: SimActor in simulation.near.living:
		if each.prey == Outcome.HERO and each.memory != SimActor.Memory.NONE:
			fought += 1
			still += int(stood)
			return
