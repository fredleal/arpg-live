class_name Recording
extends RefCounted
## A run as plain data that can be saved, loaded and replayed: the parts that `RunData` reads,
## plus `ticks`, how long it lasted. The format is in `docs/recordings.md`.

const KEYS: Array[String] = ["seed", "bounds", "actors", "commands", "ticks"]


## A recording of a run that has not advanced yet. It has no `ticks`: add them at the end.
static func of_start(simulation: Simulation) -> Dictionary:
	var area := simulation.bounds
	var data := {
		"seed": simulation.seed_value,
		"bounds": [area.position.x, area.position.y, area.size.x, area.size.y],
		"actors": simulation.actors().map(_actor_data),
		"commands": [],
	}
	if simulation.floor_map != null:
		data["floor"] = Array(simulation.floor_map.rows)
	if simulation.exit_radius > 0:
		var at := simulation.exit_point
		data["exit"] = {"position": [at.x, at.y], "radius": simulation.exit_radius}
		if simulation.exit_guard != 0:
			data["exit"]["guard"] = simulation.exit_guard
	if not simulation.chests.is_empty():
		data["chests"] = simulation.chests.map(ChestData.write)
	# Left out when it is the seed, so that older recordings are written as before.
	if simulation.rng.seeded_with() != simulation.seed_value:
		data["loot_seed"] = simulation.rng.seeded_with()
	if not simulation.hero_class.is_empty():
		data["class"] = simulation.hero_class
	if simulation.allows_developer:
		data["developer"] = true
	_write_rules(simulation, data)
	return data


## The rules that only some runs have, so that the others are written as before.
static func _write_rules(simulation: Simulation, data: Dictionary) -> void:
	WaveData.write_into(simulation.waves, data)
	RewardData.write_into(simulation.rewards, data)
	TurnData.write_into(simulation, data)
	BurstData.write_into(simulation, data)
	if simulation.beat_ticks > 0:
		data["beat"] = simulation.beat_ticks
	RunEventData.write_into(simulation.run_events, data)
	GoldData.write_into(simulation.gold, data)
	if simulation.reactions != null:
		data["reactions"] = ReactionData.write(simulation.reactions)
	if simulation.companion != null:
		data["companion"] = CompanionData.write(simulation.companion)
	if simulation.power_ups.deck != null:
		data["power_ups"] = PowerUpData.write(simulation.power_ups.deck)


static func add_command(data: Dictionary, tick: int, command: SimCommand) -> void:
	var entry := {"tick": tick}
	entry.merge(CommandData.write(command))
	data["commands"].append(entry)


## Problems go to `check`: do not advance a run that has any.
static func read(data: Dictionary, check: DataCheck) -> RunData:
	check.object(data, "recording", KEYS, RunData.OPTIONAL_KEYS)
	var run := RunData.read(data, check)
	if run.last_command_tick > maxi(RunData.read_ticks(data, "recording", check), 0):
		check.fail("recording", "a command comes after the last tick")
	return run


## Runs the whole recording as fast as it can. With problems in `check`, it does not advance.
static func replay(data: Dictionary, check: DataCheck) -> Simulation:
	var run := read(data, check)
	if check.errors.is_empty():
		for tick in int(data["ticks"]):
			run.advance()
	return run.simulation


## Returns an empty dictionary when the file is missing or is not a JSON object.
static func load_file(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func save_file(path: String, data: Dictionary) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	# Full precision, so that loading gives back exactly the same numbers.
	file.store_string(JSON.stringify(data, "  ", false, true) + "\n")
	return file.get_error()


static func _actor_data(actor: SimActor) -> Dictionary:
	var data := ActorData.write(actor.stats, actor.position, actor.prey)
	AbilityData.write_state(actor, data)
	var room := actor.room
	if room.has_area():
		data["room"] = [room.position.x, room.position.y, room.size.x, room.size.y]
	if not actor.worn.is_empty():
		data["wears"] = LootData.write_worn(actor.worn_items())
	# A hero that came down the stairs hurt. The dead are left as they were written before.
	var missing := actor.health.maximum - actor.health.current
	if missing > 0 and not actor.health.is_dead():
		data["hurt"] = missing
	if actor.potions > 0:
		data["carries"] = LootData.write_worn(Potions.carried(actor))
	return data
