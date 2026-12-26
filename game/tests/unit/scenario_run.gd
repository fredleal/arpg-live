class_name ScenarioRun
extends RefCounted
## What a scenario expects of the whole run rather than of one actor: its items on the floor, the
## cards on offer, or how many have not died.


## Problems of an expectation about the items on the floor or about how many have not died.
static func check_data(data: Dictionary, where: String, check: DataCheck) -> void:
	var key := "floor" if data.has("floor") else "living"
	if data.keys().size() > 2:
		check.fail(where, "has '%s' or an actor, not both" % key)
	if key == "floor":
		ScenarioFloor.check_list(data, where, check)
	else:
		check.integer(data, key, where)


static func differences(data: Dictionary, simulation: Simulation) -> PackedStringArray:
	if data.has("offer"):
		var offered := simulation.power_ups.offered
		var wanted: Array = data["offer"].map(func(each: Variant) -> int: return int(each))
		var message := "offer: expected %s, got %s"
		return [] if wanted == Array(offered) else [message % [wanted, offered]]
	if data.has("floor"):
		return ScenarioFloor.differences(data["floor"], simulation)
	var living := simulation.near.living.size()
	if living == int(data["living"]):
		return []
	return ["living: expected %d, got %d" % [data["living"], living]]
