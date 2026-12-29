class_name SaveGold
extends RefCounted
## The part of a save about gold: what is there to pay with and what was bought (`Shop`).

var gold := 0
## The level of the weapon place.
var forge := 0
## Whether a potion was bought for the next run.
var potion := false


## Version 6 had no gold.
static func add_to(data: Dictionary) -> Dictionary:
	return data.merged({"gold": 0, "forge": 0, "potion": false}, true)


static func read(data: Dictionary, check: DataCheck) -> SaveGold:
	var found := SaveGold.new()
	for key: String in ["gold", "forge"]:
		check.at_least(data, key, 0, "save")
	found.gold = check.integer(data, "gold", "save")
	found.forge = check.integer(data, "forge", "save")
	found.potion = check.boolean(data, "potion", "save")
	return found


func written() -> Dictionary:
	return {"gold": gold, "forge": forge, "potion": potion}
