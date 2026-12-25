class_name LootData
extends RefCounted
## A drop table as plain data, in both directions. The format is in `docs/scenarios.md`.

const KINDS: Array[String] = ["weapon", "armor", "charm"]
const NUMBERS: Array[String] = ["damage", "max_health", "speed"]


static func read_drops(value: Variant, where: String, check: DataCheck) -> DropTable:
	var data := check.object(value, where, ["nothing", "items"])
	var table := DropTable.new()
	table.nothing = check.integer(data, "nothing", where)
	check.at_least(data, "nothing", 0, where)
	for entry: Variant in check.list(data, "items", where):
		table.entries.append(_read_entry(entry, where + " item", check))
	return table


static func write_drops(table: DropTable) -> Dictionary:
	return {"nothing": table.nothing, "items": table.entries.map(_entry_data)}


static func _read_entry(value: Variant, where: String, check: DataCheck) -> DropEntry:
	var data := check.object(value, where, ["weight", "name", "kind"], NUMBERS)
	var entry := DropEntry.new()
	entry.weight = check.integer(data, "weight", where)
	check.at_least(data, "weight", 0, where)
	entry.item = Item.new()
	if not data.get("name", "") is String:
		check.fail(where, "'name' must be a text")
	entry.item.title = str(data.get("name", ""))
	var kind := KINDS.find(str(data.get("kind")))
	if kind < 0:
		check.fail(where, "'kind' must be one of %s" % ", ".join(KINDS))
	entry.item.kind = maxi(kind, 0) as Item.Kind
	entry.item.damage = check.integer(data, "damage", where)
	entry.item.max_health = check.integer(data, "max_health", where)
	entry.item.speed = check.number(data, "speed", where)
	return entry


## Numbers at 0 are left out.
static func _entry_data(entry: DropEntry) -> Dictionary:
	var item := entry.item
	var data := {"weight": entry.weight, "name": item.title, "kind": KINDS[item.kind]}
	var added := [item.damage, item.max_health, item.speed]
	for index in NUMBERS.size():
		if added[index] != 0:
			data[NUMBERS[index]] = added[index]
	return data
