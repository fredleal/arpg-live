class_name SkillUses
extends RefCounted
## Counts the uses of the skills of one hero from what each use costs: a wait, or else the charge
## that the defeats filled.

var count := 0

var _ready_at := {}
var _filled := 0


## Call it after each tick of a floor, the first of which is tick 1.
func add_tick(hero: SimActor, tick: int) -> void:
	if tick == 1:
		_ready_at = {}
		_filled = 0
	for skill: CommandAbility in hero.stats.skills:
		var name := skill.command_name()
		var ready: int = hero.ready_at.get(name, 0)
		count += int(ready > _ready_at.get(name, 0))
		_ready_at[name] = ready
	count += int(hero.filled < _filled)
	_filled = hero.filled
