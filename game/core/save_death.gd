class_name SaveDeath
extends RefCounted
## The part of a save about death: how often the hero of the class has paid for one, and the result
## of the dice that the player has not yet seen (`DeathDice`).

var deaths := 0
## `result`, `amount`, `item` and `free`, or empty once it was seen.
var fate := {}


## Version 7 had no dice of death.
static func add_to(data: Dictionary) -> Dictionary:
	return data.merged({"deaths": 0, "fate": {}}, true)


static func read(data: Dictionary, check: DataCheck) -> SaveDeath:
	var found := SaveDeath.new()
	check.at_least(data, "deaths", 0, "save")
	found.deaths = check.integer(data, "deaths", "save")
	var fate: Variant = data.get("fate")
	if not fate is Dictionary:
		check.fail("save", "'fate' must be an object")
	elif not fate.is_empty():
		check.object(fate, "save fate", ["result", "amount", "item", "free"])
		found.fate = {
			"result": str(fate.get("result")),
			"amount": check.integer(fate, "amount", "save fate"),
			"item": str(fate.get("item")),
			"free": check.boolean(fate, "free", "save fate"),
		}
	return found


func written() -> Dictionary:
	return {"deaths": deaths, "fate": fate}
