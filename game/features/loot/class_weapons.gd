class_name ClassWeapons
extends Resource
## The weapons that drop for one class of hero, so that a new class is data. Its file name is the
## name of the class. A table that drops any weapon drops one of these in its place.

const FOLDER := "res://features/loot/classes/"

## What enemies can drop.
@export var found: Array[Item] = []
## What chests can give.
@export var chest: Array[Item] = []


## Without a file the class has no weapons, and none drops for it.
static func of(class_id: String) -> ClassWeapons:
	# Looked up in the list, so that a name can never lead to another file.
	if ResourceLoader.list_directory(FOLDER).has(class_id + ".tres"):
		return load(FOLDER + class_id + ".tres")
	return ClassWeapons.new()


## Each weapon of the class once.
func all() -> Array[Item]:
	var items: Array[Item] = found.duplicate()
	for item: Item in chest:
		if item not in items:
			items.append(item)
	return items


## `rules` with the weapons of this class in every table of its enemies and chests.
func applied_to(rules: DungeonRules) -> DungeonRules:
	var copy: DungeonRules = rules.duplicate()
	var made: Dictionary[ActorStats, ActorStats] = {}
	copy.enemy = _kind(rules.enemy, made)
	var others: Array[ActorStats] = []
	for stats: ActorStats in rules.more_enemies:
		others.append(_kind(stats, made))
	copy.more_enemies = others
	copy.healer = _kind(rules.healer, made)
	copy.boss = _kind(rules.boss, made)
	if rules.chest_drops != null:
		copy.chest_drops = chest_in(rules.chest_drops)
	return copy


## `table` of an enemy, with these weapons in place of its own.
func found_in(table: DropTable) -> DropTable:
	return _replaced(table, found)


## `table` of a chest, with these weapons in place of its own.
func chest_in(table: DropTable) -> DropTable:
	return _replaced(table, chest)


## A copy of `stats`, one for each kind, which keeps its name. Without drops it is `stats` itself.
func _kind(stats: ActorStats, made: Dictionary[ActorStats, ActorStats]) -> ActorStats:
	if stats == null or stats.drops == null:
		return stats
	if not made.has(stats):
		var copy: ActorStats = stats.duplicate()
		if not stats.resource_path.is_empty():
			copy.resource_name = stats.resource_path.get_file().get_basename()
		copy.drops = found_in(stats.drops)
		made[stats] = copy
	return made[stats]


## Every weight is multiplied by the number of weapons, so that each kind stays as likely.
func _replaced(table: DropTable, weapons: Array[Item]) -> DropTable:
	var copy: DropTable = table.duplicate()
	var parts := maxi(weapons.size(), 1)
	copy.nothing = table.nothing * parts
	var entries: Array[DropEntry] = []
	for entry: DropEntry in table.entries:
		if entry.item.kind != Item.Kind.WEAPON:
			entries.append(_entry(entry.item, entry.weight * parts))
			continue
		if weapons.is_empty():
			copy.nothing += entry.weight
		for weapon: Item in weapons:
			entries.append(_entry(weapon, entry.weight))
	copy.entries = entries
	return copy


func _entry(item: Item, weight: int) -> DropEntry:
	var entry := DropEntry.new()
	entry.item = item
	entry.weight = weight
	return entry
