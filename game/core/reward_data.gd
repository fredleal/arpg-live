class_name RewardData
extends RefCounted
## The rewards of cleared rooms as plain data, in both directions. The format is in
## `docs/scenarios.md`.


## After the actors, whose ids the rooms name. A run may have no rewards.
static func read_into(simulation: Simulation, run: Dictionary, check: DataCheck) -> void:
	if not run.has("rewards"):
		return
	var data := check.object(run["rewards"], "rewards", ["heal_percent", "rooms"])
	simulation.rewards.heal_percent = check.integer(data, "heal_percent", "rewards")
	check.at_least(data, "heal_percent", 1, "rewards")
	for room: Variant in check.list(data, "rooms", "rewards"):
		var ids: Array = room if room is Array else []
		var known := func(id: Variant) -> bool:
			return id is float and id == int(id) and simulation.actor(int(id)) != null
		if ids.is_empty() or not ids.all(known):
			check.fail("rewards", "a room is a list of actor ids, not empty")
		else:
			simulation.rewards.rooms.append(PackedInt32Array(ids))


## Nothing for a run without rewards, so that other recordings are written as before.
static func write_into(rewards: RoomRewards, data: Dictionary) -> void:
	if rewards.heal_percent > 0:
		data["rewards"] = {
			"heal_percent": rewards.heal_percent,
			"rooms": rewards.rooms.map(func(room: PackedInt32Array) -> Array: return Array(room)),
		}
