class_name RarityData
extends RefCounted
## Rarity rules and bonuses of items as plain data, in both directions. The format is in
## `docs/scenarios.md`.

## More would be a mistake, and sums of them could overflow.
const MAX_NUMBER := 100000


static func read(value: Variant, where: String, check: DataCheck) -> RarityRules:
	var data := check.object(value, where, ["weights", "bonuses"])
	var rules := RarityRules.new()
	for weight: Variant in check.numbers(data, "weights", where, Item.MAX_BONUSES + 1):
		rules.weights.append(_whole(weight, 0, where + " weights", check))
	var ranges := _by_stat(data.get("bonuses", {}), where + " bonuses", check)
	for stat: Item.Stat in ranges:
		rules.ranges[stat] = _read_range(ranges, stat, where + " bonuses", check)
	if rules.weights == PackedInt32Array([0, 0, 0]):
		check.fail(where, "one of the 'weights' must be above 0")
	if rules.ranges.size() < Item.MAX_BONUSES:
		check.fail(where, "'bonuses' needs at least %d kinds" % Item.MAX_BONUSES)
	return rules


static func write(rules: RarityRules) -> Dictionary:
	var ranges := {}
	for stat: Item.Stat in rules.ranges:
		ranges[Item.stat_name(stat)] = [rules.ranges[stat].x, rules.ranges[stat].y]
	return {"weights": Array(rules.weights), "bonuses": ranges}


## The bonuses of one item: at most `Item.MAX_BONUSES`, each above 0.
static func read_bonuses(
	value: Variant, where: String, check: DataCheck
) -> Dictionary[Item.Stat, int]:
	var bonuses: Dictionary[Item.Stat, int] = {}
	var amounts := _by_stat(value, where, check)
	for stat: Item.Stat in amounts:
		bonuses[stat] = _whole(amounts[stat], 1, where, check)
	if bonuses.size() > Item.MAX_BONUSES:
		check.fail(where, "at most %d bonuses on an item" % Item.MAX_BONUSES)
	return bonuses


static func write_bonuses(bonuses: Dictionary[Item.Stat, int]) -> Dictionary:
	var data := {}
	for stat: Item.Stat in bonuses:
		data[Item.stat_name(stat)] = bonuses[stat]
	return data


## The values of an object whose keys are names of stats, by stat.
static func _by_stat(value: Variant, where: String, check: DataCheck) -> Dictionary:
	var names := Item.Stat.values().map(Item.stat_name)
	var data := check.object(value, where, [], names)
	var found := {}
	for stat: Item.Stat in Item.Stat.values():
		if data.has(Item.stat_name(stat)):
			found[stat] = data[Item.stat_name(stat)]
	return found


static func _read_range(
	ranges: Dictionary, stat: Item.Stat, where: String, check: DataCheck
) -> Vector2i:
	var name := Item.stat_name(stat)
	var ends := check.numbers({name: ranges[stat]}, name, where, 2)
	var from := _whole(ends[0], 1, where, check)
	return Vector2i(from, _whole(ends[1], from, where, check))


static func _whole(value: Variant, minimum: int, where: String, check: DataCheck) -> int:
	var is_number := value is float or value is int
	if is_number and value >= minimum and value <= MAX_NUMBER and value == floorf(value):
		return int(value)
	check.fail(where, "must be a whole number from %d to %d" % [minimum, MAX_NUMBER])
	return minimum
