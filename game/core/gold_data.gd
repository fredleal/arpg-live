class_name GoldData
extends RefCounted
## The gold of a run as plain data, in both directions. The format is in `docs/scenarios.md`. The
## numbers are those of the game, so that no path comes from data.

const TABLE: GoldTable = preload("res://features/gold/gold.tres")
const KEYS: Array[String] = ["seed", "held", "forge", "more"]


## Call it once the actors are there: the hero gets what its weapon place adds.
static func read_into(simulation: Simulation, run: Dictionary, check: DataCheck) -> void:
	if not run.has("gold"):
		return
	var data := check.object(run["gold"], "gold", ["seed"], KEYS)
	var state := simulation.gold
	state.table = TABLE
	state.seed = check.integer(data, "seed", "gold")
	for key: String in ["held", "forge", "more"]:
		check.at_least(data, key, 0, "gold")
	state.held = check.integer(data, "held", "gold")
	state.forge = check.integer(data, "forge", "gold")
	state.more_percent = check.integer(data, "more", "gold")
	if simulation.actor(Outcome.HERO) != null:
		GoldRules.forge(simulation)


## Nothing for a run without gold. Called for the start of a run, with no pile on the floor.
static func write_into(state: GoldState, data: Dictionary) -> void:
	if state.table == null:
		return
	var gold := {"seed": state.seed, "held": state.held}
	gold.merge({"forge": state.forge, "more": state.more_percent})
	data["gold"] = gold
