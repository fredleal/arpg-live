class_name PotionTally
extends RefCounted
## Counts the potions that a robot's hero found and drank in a run.

var _hero_id: int
var _found := 0
var _drunk := 0


func _init(hero_id: int) -> void:
	_hero_id = hero_id


## Call it after each tick with the potions the hero carried before it and the commands of it.
## A robot only asks to drink when it can.
func add_tick(hero: SimActor, carried: int, commands: Array[SimCommand]) -> void:
	var drinks := func(each: SimCommand) -> bool:
		return each.actor == _hero_id and each.kind == SimCommand.Kind.DRINK
	var drunk := commands.filter(drinks).size()
	_drunk += drunk
	_found += hero.potions - carried + drunk


## `found`, `drunk`, and those the `hero` has `left`.
func of(hero: SimActor) -> Dictionary:
	return {"found": _found, "drunk": _drunk, "left": hero.potions}
