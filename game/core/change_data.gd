class_name ChangeData
extends RefCounted
## The change at half health of a boss as plain data, in both directions. The format is in
## `docs/scenarios.md`.


## `volley` of the data of an actor, and its `turn`, which needs it.
static func read_into(
	stats: ActorStats, actor: Dictionary, where: String, check: DataCheck
) -> void:
	if actor.has("volley"):
		stats.volley = ActorData.read_attack(actor["volley"], where, "volley", check)
	if not actor.has("turn"):
		return
	var data := check.object(actor["turn"], where + " turn", ["ticks", "attack"], [])
	var ability := stats.volley_ability()
	if ability == null:
		check.fail(where, "'turn' needs 'volley'")
		return
	ability.turn_ticks = check.integer(data, "ticks", where)
	check.at_least(data, "ticks", 1, where)
	ability.turned = ActorData.read_attack(data.get("attack", {}), where, "turn", check)


static func write_into(stats: ActorStats, data: Dictionary) -> void:
	var ability := stats.volley_ability()
	if ability.turned != null:
		var turned := ActorData.attack_data(ability.turned)
		data["turn"] = {"ticks": ability.turn_ticks, "attack": turned}
