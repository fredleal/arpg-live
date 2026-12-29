class_name RuleData
extends RefCounted
## The rules of a run that are read before its actors: reactions, turns and marks.


static func read_into(simulation: Simulation, data: Dictionary, check: DataCheck) -> void:
	ReactionData.read_into(simulation, data, check)
	TurnData.read_into(simulation, data, check)
	BurstData.read_into(simulation, data, check)
