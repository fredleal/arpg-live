class_name ChestData
extends RefCounted
## The chests of a run as plain data, in both directions. The format is in `docs/scenarios.md`.


## Adds the chests to `simulation`, whose floor and actors are already there.
static func read_into(simulation: Simulation, data: Dictionary, check: DataCheck) -> void:
	if not data.has("chests"):
		return
	var values := check.list(data, "chests", "run")
	if values.size() > RunData.MAX_ACTORS:
		check.fail("run", "at most %d chests" % RunData.MAX_ACTORS)
		return
	for index in values.size():
		_read(simulation, values[index], "chest %d" % (index + 1), check)


static func write(chest: Chest) -> Dictionary:
	return {
		"position": [chest.position.x, chest.position.y],
		"guards": Array(chest.guards),
		"drops": LootData.write_drops(chest.drops),
	}


static func _read(simulation: Simulation, value: Variant, where: String, check: DataCheck) -> void:
	var data := check.object(value, where, ["position", "guards", "drops"])
	var at := check.point(data, "position", where)
	var drops := LootData.read_drops(data.get("drops", {}), where + " drops", check)
	var guards := PackedInt32Array()
	for guard: Variant in check.list(data, "guards", where):
		var id := check.integer({"guards": guard}, "guards", where)
		if simulation.actor(id) == null:
			check.fail(where, "'guards' must be ids of actors")
		else:
			guards.append(id)
	simulation.add_chest(at, guards, drops)
