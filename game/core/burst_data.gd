class_name BurstData
extends RefCounted
## The table of the marks of a run as plain data, in both directions. The format is in
## `docs/scenarios.md`.

const WHOLE: Array[String] = ["max_marks", "damage_per_mark", "pass_damage", "life_health"]
const REAL: Array[String] = ["pass_radius", "life_reach"]


static func read_into(simulation: Simulation, data: Dictionary, check: DataCheck) -> void:
	if not data.has("marks"):
		return
	var keys: Array[String] = WHOLE + REAL
	var found := check.object(data["marks"], "marks", keys)
	var table := MarkBurst.new()
	for key: String in WHOLE:
		table.set(key, check.integer(found, key, "marks"))
	for key: String in REAL:
		table.set(key, check.number(found, key, "marks"))
	for key: String in keys:
		check.at_least(found, key, 0, "marks")
	simulation.marks.table = table


static func write_into(simulation: Simulation, data: Dictionary) -> void:
	var table := simulation.marks.table
	if table == null:
		return
	var written := {}
	for key: String in WHOLE + REAL:
		written[key] = table.get(key)
	data["marks"] = written
