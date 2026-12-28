class_name RunEventData
extends RefCounted
## The events of a floor as plain data, in both directions. The format is in `docs/scenarios.md`.
## An event is named, and only a file of `FOLDER` can be, so that no path comes from data.

const FOLDER := "res://features/events"


static func read_into(simulation: Simulation, run: Dictionary, check: DataCheck) -> void:
	if not run.has("run_events"):
		return
	var data := check.object(run["run_events"], "run_events", ["waiting"], ["more_loot"])
	var state := simulation.run_events
	state.more_loot_percent = check.integer(data, "more_loot", "run_events")
	check.at_least(data, "more_loot", 0, "run_events")
	for value: Variant in check.list(data, "waiting", "run_events"):
		var one := check.object(value, "run event", ["name", "room"])
		var room := check.numbers(one, "room", "run event", 4)
		var event := _named(check.text(one, "name", "run event"))
		if event == null:
			check.fail("run event", "'name' must be that of an event")
			continue
		state.waiting.append(event)
		state.rooms.append(Rect2(room[0], room[1], room[2], room[3]))


## Nothing for a run without events, so that other recordings are written as before. Called for the
## start of a run, when none has happened yet.
static func write_into(state: RunEventState, data: Dictionary) -> void:
	if state.waiting.is_empty() and state.more_loot_percent == 0:
		return
	var waiting := []
	for index in state.waiting.size():
		var room := state.rooms[index]
		var at := [room.position.x, room.position.y, room.size.x, room.size.y]
		waiting.append({"name": state.waiting[index].id, "room": at})
	data["run_events"] = {"waiting": waiting}
	if state.more_loot_percent > 0:
		data["run_events"]["more_loot"] = state.more_loot_percent


static func _named(name: String) -> RunEvent:
	var file := name + ".tres"
	if file not in ResourceLoader.list_directory(FOLDER):
		return null
	return load(FOLDER.path_join(file)) as RunEvent
