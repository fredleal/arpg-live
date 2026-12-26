class_name DashData
extends RefCounted
## A dash as plain data, in both directions. The format is in `docs/scenarios.md`.

## A longer dash or one that lasts more is a mistake in the data.
const MAX_DASH_METERS := 100.0
const MAX_DASH_TICKS := 600


static func read(value: Variant, where: String, check: DataCheck) -> DashStats:
	var data := check.object(value, where, ["distance", "ticks", "cooldown_ticks"])
	var dash := DashStats.new()
	dash.distance = check.number(data, "distance", where)
	dash.ticks = check.integer(data, "ticks", where)
	dash.cooldown_ticks = check.integer(data, "cooldown_ticks", where)
	check.at_least(data, "distance", 0, where)
	check.at_least(data, "ticks", 1, where)
	check.at_least(data, "cooldown_ticks", 0, where)
	if dash.distance > MAX_DASH_METERS or dash.ticks > MAX_DASH_TICKS:
		var message := "'distance' is at most %d and 'ticks' at most %d"
		check.fail(where, message % [MAX_DASH_METERS, MAX_DASH_TICKS])
	return dash


static func write(dash: DashStats) -> Dictionary:
	var data := {"distance": dash.distance, "ticks": dash.ticks}
	data["cooldown_ticks"] = dash.cooldown_ticks
	return data
