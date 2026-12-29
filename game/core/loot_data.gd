class_name LootData
extends RefCounted
## Items and drop tables as plain data, in both directions. The format is in `docs/scenarios.md`.

const KINDS: Array[String] = ["weapon", "armor", "charm", "potion"]
const NUMBERS: Array[String] = ["damage", "max_health", "speed", "heals", "carry"]
const OPTIONAL: Array[String] = [
	"damage", "max_health", "speed", "heals", "carry", "bonuses", "attack", "skill", "cracked"
]
## The sum of the weights of a table must fit a draw of `Rng`.
const MAX_WEIGHTS := 1000000000


static func read_drops(value: Variant, where: String, check: DataCheck) -> DropTable:
	var data := check.object(value, where, ["nothing", "items"], ["rarity"])
	var table := DropTable.new()
	table.nothing = check.integer(data, "nothing", where)
	check.at_least(data, "nothing", 0, where)
	for entry: Variant in check.list(data, "items", where):
		table.entries.append(_read_entry(entry, where + " item", check))
	_check_weights(table, where, check)
	if data.has("rarity"):
		table.rarity = RarityData.read(data["rarity"], where + " rarity", check)
	return table


static func write_drops(table: DropTable) -> Dictionary:
	var data := {"nothing": table.nothing, "items": table.entries.map(_entry_data)}
	if table.rarity != null:
		data["rarity"] = RarityData.write(table.rarity)
	return data


## Each weight first, so that the sum cannot overflow.
static func _check_weights(table: DropTable, where: String, check: DataCheck) -> void:
	var too_large := func(weight: int) -> bool: return weight > MAX_WEIGHTS
	var weights := table.entries.map(func(entry: DropEntry) -> int: return entry.weight)
	weights.append(table.nothing)
	if weights.any(too_large) or table.total_weight() > MAX_WEIGHTS:
		check.fail(where, "the weights must add up to at most %d" % MAX_WEIGHTS)


## What the actor wears and carries at the start, the health it lacks, and the locks and charge of
## its skills.
static func read_start(actor: SimActor, data: Dictionary, where: String, check: DataCheck) -> void:
	for item: Item in LootData.read_brought(data, where, check):
		Loot.give(actor, item)
	if data.has("hurt"):
		_read_hurt(actor, data, where, check)
	AbilityData.read_state(actor, data, where, check)


## After what it wears, which may raise the maximum.
static func _read_hurt(actor: SimActor, data: Dictionary, where: String, check: DataCheck) -> void:
	var hurt := check.integer(data, "hurt", where)
	if hurt < 0 or hurt >= actor.health.maximum:
		check.fail(where, "'hurt' must be from 0 to below the maximum health")
	else:
		actor.health.apply_damage(hurt)


## What an actor has at the start: what it `wears` and the potions it `carries`.
static func read_brought(data: Dictionary, where: String, check: DataCheck) -> Array[Item]:
	var items: Array[Item] = []
	if data.has("wears"):
		items = read_worn(check.list(data, "wears", where), where + " wears", check)
	if data.has("carries"):
		var carried := check.list(data, "carries", where)
		items.append_array(_read_carried(carried, where + " carries", check))
	return items


static func _read_carried(values: Array, where: String, check: DataCheck) -> Array[Item]:
	var items: Array[Item] = []
	for value: Variant in values:
		var data := check.object(value, where, ["name", "kind"], OPTIONAL)
		var item := _read_item(data, where, check)
		if item.kind != Item.Kind.POTION:
			check.fail(where, "only potions are carried")
		elif values.size() > item.carry:
			check.fail(where, "more potions than 'carry' allows")
		items.append(item)
	return items


## A list of worn items, at most one of each kind, and no potion.
static func read_worn(values: Array, where: String, check: DataCheck) -> Array[Item]:
	var items: Array[Item] = []
	var kinds: Array[Item.Kind] = []
	for value: Variant in values:
		var data := check.object(value, where, ["name", "kind"], OPTIONAL)
		var item := _read_item(data, where, check)
		if kinds.has(item.kind):
			check.fail(where, "at most one item of each kind")
		if item.kind == Item.Kind.POTION:
			check.fail(where, "a potion is not worn")
		kinds.append(item.kind)
		items.append(item)
	return items


static func write_worn(items: Array[Item]) -> Array:
	return items.map(_item_data)


static func _read_entry(value: Variant, where: String, check: DataCheck) -> DropEntry:
	var data := check.object(value, where, ["weight", "name", "kind"], OPTIONAL)
	var entry := DropEntry.new()
	entry.weight = check.integer(data, "weight", where)
	check.at_least(data, "weight", 0, where)
	entry.item = _read_item(data, where, check)
	return entry


static func _read_item(data: Dictionary, where: String, check: DataCheck) -> Item:
	var item := Item.new()
	if not data.get("name", "") is String:
		check.fail(where, "'name' must be a text")
	item.title = str(data.get("name", ""))
	var kind := KINDS.find(str(data.get("kind")))
	if kind < 0:
		check.fail(where, "'kind' must be one of %s" % ", ".join(KINDS))
	item.kind = maxi(kind, 0) as Item.Kind
	item.damage = check.integer(data, "damage", where)
	item.max_health = check.integer(data, "max_health", where)
	item.speed = check.number(data, "speed", where)
	item.heals = check.integer(data, "heals", where)
	item.carry = check.integer(data, "carry", where)
	if item.kind == Item.Kind.POTION and (item.heals <= 0 or item.carry <= 0):
		check.fail(where, "a potion needs 'heals' and 'carry' above 0")
	item.cracked = check.boolean(data, "cracked", where) if data.has("cracked") else false
	if data.has("bonuses"):
		item.bonuses = RarityData.read_bonuses(data["bonuses"], where + " bonuses", check)
	if data.has("attack"):
		item.attack = ActorData.read_attack(data["attack"], where, "attack", check)
	if data.has("skill"):
		item.skill = AbilityBook.variant(str(data["skill"]))
		if item.skill == null:
			check.fail(where, "no skill of a weapon is named '%s'" % data["skill"])
	return item


## Numbers at 0 are left out.
static func _entry_data(entry: DropEntry) -> Dictionary:
	var data := {"weight": entry.weight}
	data.merge(_item_data(entry.item))
	return data


static func _item_data(item: Item) -> Dictionary:
	var data := {"name": item.title, "kind": KINDS[item.kind]}
	var added := [item.damage, item.max_health, item.speed, item.heals, item.carry]
	for index in NUMBERS.size():
		if added[index] != 0:
			data[NUMBERS[index]] = added[index]
	if item.cracked:
		data["cracked"] = true
	if not item.bonuses.is_empty():
		data["bonuses"] = RarityData.write_bonuses(item.bonuses)
	if item.attack != null:
		data["attack"] = ActorData.attack_data(item.attack)
	if item.skill != null:
		data["skill"] = item.skill_name()
	return data
