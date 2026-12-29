class_name ScenarioRun
extends RefCounted
## What a scenario expects of the whole run rather than of one actor: its items on the floor, the
## cards on offer, how many have not died, where the companion is, or the gold.

## Those that `check_data` reads.
const KINDS: Array[String] = ["floor", "living", "companion", "gold", "piles"]


static func is_of_run(data: Dictionary) -> bool:
	return KINDS.any(func(kind: String) -> bool: return data.has(kind))


## Problems of an expectation about one of `KINDS`.
static func check_data(data: Dictionary, where: String, check: DataCheck) -> void:
	var key: String = KINDS.filter(func(kind: String) -> bool: return data.has(kind))[0]
	if data.keys().size() > 2:
		check.fail(where, "has '%s' or an actor, not both" % key)
	if key == "companion":
		check.point(data, key, where)
	elif key == "floor":
		ScenarioFloor.check_list(data, where, check)
	elif key == "piles":
		for value: Variant in check.list(data, key, where):
			var pile := check.object(value, where + " pile", ["amount", "position"])
			check.integer(pile, "amount", where)
			check.point(pile, "position", where)
	else:
		check.integer(data, key, where)


static func differences(data: Dictionary, simulation: Simulation) -> PackedStringArray:
	if data.has("offer"):
		var offered := simulation.power_ups.offered
		var wanted: Array = data["offer"].map(func(each: Variant) -> int: return int(each))
		var message := "offer: expected %s, got %s"
		return [] if wanted == Array(offered) else [message % [wanted, offered]]
	if data.has("companion"):
		return _companion(data, simulation)
	if data.has("floor"):
		return ScenarioFloor.differences(data["floor"], simulation)
	if data.has("gold") or data.has("piles"):
		return _gold(data, simulation)
	var living := simulation.near.living.size()
	if living == int(data["living"]):
		return []
	return ["living: expected %d, got %d" % [data["living"], living]]


static func _gold(data: Dictionary, simulation: Simulation) -> PackedStringArray:
	if data.has("piles"):
		return _piles(data["piles"], simulation)
	var held := simulation.gold.held
	var right := held == int(data["gold"])
	return [] if right else ["gold: expected %d, got %d" % [data["gold"], held]]


## All the piles of gold, in the order they got to the floor.
static func _piles(wanted: Array, simulation: Simulation) -> PackedStringArray:
	var piles := simulation.gold.piles
	var right := piles.size() == wanted.size()
	for index in mini(piles.size(), wanted.size()):
		var at := DataCheck.new().point(wanted[index], "position", "")
		var near := piles[index].position.distance_to(at) <= ScenarioExpectation.TOLERANCE
		right = right and near and piles[index].amount == int(wanted[index]["amount"])
	if right:
		return []
	var got := piles.map(func(pile: GoldPile) -> Array: return [pile.amount, pile.position])
	return ["piles: expected %s, got %s" % [wanted, got]]


static func _companion(data: Dictionary, simulation: Simulation) -> PackedStringArray:
	var companion := simulation.companion
	if companion == null:
		return ["there is no companion"]
	var wanted := DataCheck.new().point(data, "companion", "")
	if companion.position.distance_to(wanted) <= ScenarioExpectation.TOLERANCE:
		return []
	return ["companion: expected %s, got %s" % [wanted, companion.position]]
