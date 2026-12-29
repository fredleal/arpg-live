class_name RuleData
extends RefCounted
## The rules of a run that are read before its actors: reactions, turns, marks and the beat.

## Those of their keys that `RunData` does not list itself.
const KEYS: Array[String] = ["marks", "beat"]


static func read_into(simulation: Simulation, data: Dictionary, check: DataCheck) -> void:
	ReactionData.read_into(simulation, data, check)
	TurnData.read_into(simulation, data, check)
	BurstData.read_into(simulation, data, check)
	simulation.beat_ticks = check.integer(data, "beat", "run")
	check.at_least(data, "beat", 0, "run")
