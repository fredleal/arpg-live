class_name HintMoment
extends RefCounted
## What is going on around the hero that a hint can help with (`HintRules`).

var hero: SimActor
## A warning lies under the hero.
var warned := false
## The enemies within `HintRules.NEAR` meters.
var near := 0
## An enemy is on screen.
var in_view := false
## The first skill that can be used now, from 0, or -1.
var ready_slot := -1
## The skills that the run has opened, past those that a first run begins with.
var opened: Array[String] = []
var exit_known := false


func _init(of: SimActor) -> void:
	hero = of


## Fills `ready_slot` and `opened` from the skills of the hero.
func read_skills(simulation: Simulation) -> void:
	for slot in mini(hero.open_skills, hero.stats.skills.size()):
		var skill := hero.stats.skills[slot]
		if slot >= hero.stats.skills_at_first:
			opened.append(skill.command_name())
		var waits: int = hero.ready_at.get(skill.command_name(), 0) - simulation.tick_count
		if ready_slot < 0 and waits <= 0 and not skill.lacks_charge(simulation, hero):
			ready_slot = slot
