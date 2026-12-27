class_name ReactionData
extends RefCounted
## Elements and the table of their reactions as plain data, in both directions. The format is in
## `docs/scenarios.md`.

const ELEMENTS: Array[String] = ["water", "lightning", "fire"]
const OPTIONAL_KEYS: Array[String] = ["ticks", "reach", "damage", "every_ticks"]


## `NONE` without the key.
static func read_element(data: Dictionary, where: String, check: DataCheck) -> ElementState.Element:
	return _element(data["element"], where, check) if data.has("element") else 0


static func element_name(element: ElementState.Element) -> String:
	return ELEMENTS[element - 1]


static func read_into(simulation: Simulation, data: Dictionary, check: DataCheck) -> void:
	if data.has("reactions"):
		simulation.reactions = read(data["reactions"], check)


static func read(value: Variant, check: DataCheck) -> ReactionTable:
	var keys := ["mark_ticks", "boss_limit_ticks", "table"]
	var data := check.object(value, "reactions", keys, ["hold_break_ticks"])
	var table := ReactionTable.new()
	table.mark_ticks = check.integer(data, "mark_ticks", "reactions")
	table.boss_limit_ticks = check.integer(data, "boss_limit_ticks", "reactions")
	check.at_least(data, "mark_ticks", 0, "reactions")
	check.at_least(data, "boss_limit_ticks", 0, "reactions")
	table.hold_break_ticks = check.integer(data, "hold_break_ticks", "reactions")
	check.at_least(data, "hold_break_ticks", 0, "reactions")
	for entry: Variant in check.list(data, "table", "reactions"):
		var reaction := _read_reaction(entry, check)
		if table.find(reaction.first, reaction.second) != null:
			check.fail("reaction", "two reactions of the same elements")
		table.reactions.append(reaction)
	return table


static func write(table: ReactionTable) -> Dictionary:
	var data := {
		"mark_ticks": table.mark_ticks,
		"boss_limit_ticks": table.boss_limit_ticks,
		"table": table.reactions.map(_write_reaction),
	}
	if table.hold_break_ticks > 0:
		data["hold_break_ticks"] = table.hold_break_ticks
	return data


static func _element(value: Variant, where: String, check: DataCheck) -> ElementState.Element:
	var index := ELEMENTS.find(value) if value is String else -1
	if index < 0:
		check.fail(where, "an element is 'water', 'lightning' or 'fire'")
	return (index + 1) as ElementState.Element


static func _read_reaction(value: Variant, check: DataCheck) -> Reaction:
	var data := check.object(value, "reaction", ["of", "effect"], OPTIONAL_KEYS)
	var reaction := Reaction.new()
	var pair := check.list(data, "of", "reaction")
	if pair.size() == 2:
		reaction.first = _element(pair[0], "reaction", check)
		reaction.second = _element(pair[1], "reaction", check)
	else:
		check.fail("reaction", "'of' must be two elements")
	var effect := str(data.get("effect")).to_upper()
	if Reaction.Effect.has(effect):
		reaction.effect = Reaction.Effect[effect]
	else:
		check.fail("reaction", "unknown effect")
	_read_numbers(reaction, data, check)
	return reaction


static func _read_numbers(reaction: Reaction, data: Dictionary, check: DataCheck) -> void:
	reaction.ticks = check.integer(data, "ticks", "reaction")
	reaction.reach = check.number(data, "reach", "reaction")
	reaction.damage = check.integer(data, "damage", "reaction")
	reaction.every_ticks = check.integer(data, "every_ticks", "reaction")
	for key: String in OPTIONAL_KEYS:
		check.at_least(data, key, 0, "reaction")
	if reaction.effect == Reaction.Effect.BURN and reaction.every_ticks < 1:
		check.fail("reaction", "a burn needs 'every_ticks' above 0")


static func _write_reaction(reaction: Reaction) -> Dictionary:
	var data := {"of": [element_name(reaction.first), element_name(reaction.second)]}
	data["effect"] = reaction.effect_name()
	if reaction.ticks > 0:
		data["ticks"] = reaction.ticks
	if reaction.reach > 0.0:
		data["reach"] = reaction.reach
	if reaction.damage > 0:
		data["damage"] = reaction.damage
	if reaction.every_ticks > 0:
		data["every_ticks"] = reaction.every_ticks
	return data
