class_name ScenarioRun
extends RefCounted
## What a scenario expects of the whole run rather than of one actor: its items on the floor, the
## cards on offer, how many have not died, or where the companion is.


## Problems of an expectation about the floor, the living or the companion.
static func check_data(data: Dictionary, where: String, check: DataCheck) -> void:
	var key := "floor" if data.has("floor") else "living"
	key = "companion" if data.has("companion") else key
	if data.keys().size() > 2:
		check.fail(where, "has '%s' or an actor, not both" % key)
	if key == "companion":
		check.point(data, key, where)
	elif key == "floor":
		ScenarioFloor.check_list(data, where, check)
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
	var living := simulation.near.living.size()
	if living == int(data["living"]):
		return []
	return ["living: expected %d, got %d" % [data["living"], living]]


static func _companion(data: Dictionary, simulation: Simulation) -> PackedStringArray:
	var companion := simulation.companion
	if companion == null:
		return ["there is no companion"]
	var wanted := DataCheck.new().point(data, "companion", "")
	if companion.position.distance_to(wanted) <= ScenarioExpectation.TOLERANCE:
		return []
	return ["companion: expected %s, got %s" % [wanted, companion.position]]
