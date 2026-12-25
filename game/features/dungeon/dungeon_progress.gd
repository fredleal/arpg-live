class_name DungeonProgress
extends RefCounted
## What goes on from one dungeon to the next: which one is next and what the hero wears.

var seed_value: int
var worn: Array[Item] = []
## Where it is saved, or "" when it is not.
var _path := ""


## `?seed=` chooses a dungeon without reading or writing the saved progress, and so does an empty
## `path`.
static func open(query: String, path: String) -> DungeonProgress:
	var progress := DungeonProgress.new()
	progress.seed_value = DungeonRun.seed_in(query)
	if path.is_empty() or not BrowserAddress.parameter(query, "seed").is_empty():
		return progress
	progress._path = path
	var save := PlayerSave.load_file(path)
	# Both are 0 before the first win, and 0 is also a seed.
	if save.last_seed != 0 or save.dungeons_won > 0:
		progress.seed_value = save.last_seed
	progress.worn = save.worn
	return progress


## As the run that was left had it: the hero wears `items`, and a chosen seed keeps nothing.
static func resume(
	seed_value: int, chosen: bool, items: Array[Item], path: String
) -> DungeonProgress:
	var progress := open("?seed=%d" % seed_value if chosen else "", path)
	progress.seed_value = seed_value
	progress.worn = items
	return progress


## Whether the player chose the seed, so that nothing is kept.
func is_chosen() -> bool:
	return _path.is_empty()


## Puts the kept items on a hero that is about to start.
func dress(hero: SimActor) -> void:
	for item: Item in worn:
		hero.wear(item)


## Leaves the dungeon of `seed_value` unwon: the next one comes, with the same items.
func skip() -> void:
	seed_value = DungeonRun.seed_after(seed_value, Outcome.Result.WON)
	if _path.is_empty():
		return
	var save := PlayerSave.load_file(_path)
	save.last_seed = seed_value
	save.save_file(_path)


## `hero` won the dungeon of `seed_value`: the next one comes, with what it wears now.
func win(hero: SimActor) -> void:
	seed_value = DungeonRun.seed_after(seed_value, Outcome.Result.WON)
	worn = hero.worn_items()
	if _path.is_empty():
		return
	# Read again, to keep what was changed since, such as the options.
	var save := PlayerSave.load_file(_path)
	save.last_seed = seed_value
	save.worn = worn
	save.dungeons_won += 1
	save.save_file(_path)
