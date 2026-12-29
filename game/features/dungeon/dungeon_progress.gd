class_name DungeonProgress
extends RefCounted
## What goes on from one dungeon to the next: which one is next and what the hero wears.

var seed_value: int
var worn: Array[Item] = []
## Where it is saved, or "" when it is not.
var _path := ""


## `?seed=` chooses a dungeon without reading or writing the saved progress, and so does an empty
## `path`. While nothing is kept yet, the dungeon is `first`.
static func open(
	query: String, path: String, first: int = DungeonRun.DEFAULT_SEED
) -> DungeonProgress:
	var progress := DungeonProgress.new()
	progress.seed_value = DungeonRun.seed_in(query)
	if path.is_empty() or not BrowserAddress.parameter(query, "seed").is_empty():
		return progress
	progress._path = path
	var save := PlayerSave.load_file(path)
	# Both are 0 before the first win, and 0 is also a seed.
	var is_kept := save.last_seed != 0 or save.dungeons_won > 0
	progress.seed_value = save.last_seed if is_kept else first
	progress.worn = save.worn
	return progress


## As the run that was left had it: the hero began wearing the same, and a chosen seed keeps
## nothing.
static func resume(left: KeptRun, path: String) -> DungeonProgress:
	var progress := open("?seed=%d" % left.seed_value if left.chosen else "", path)
	progress.seed_value = left.seed_value
	progress.worn = left.worn
	return progress


## Whether the player chose the seed, so that nothing is kept.
func is_chosen() -> bool:
	return _path.is_empty()


## Leaves the run of `seed_value` unwon, lost or skipped: the next one comes, with the same items.
func skip() -> void:
	_move_to(DungeonRun.seed_after(seed_value))


## Back to the dungeon of `lost`, which the hero wants to try again.
func go_back(lost: int) -> void:
	_move_to(lost)


func _move_to(next: int) -> void:
	seed_value = next
	if _path.is_empty():
		return
	var save := PlayerSave.load_file(_path)
	save.last_seed = seed_value
	save.save_file(_path)


## The level of the weapon place that the next run starts with.
func forge() -> int:
	return 0 if _path.is_empty() else PlayerSave.load_file(_path).purse.forge


## What the next run starts with: what the hero wears and the potion it bought.
func brought() -> Array[Item]:
	var items := worn.duplicate()
	if not _path.is_empty() and PlayerSave.load_file(_path).purse.potion:
		items.append(Shop.POTION)
	return items


## `hero` left the run of `seed_value` unwon: it keeps what it wears, for the same dungeon, and
## the `gold` it found. A run that is not `over` keeps its gold until it is. With `fallen`, the
## seed of its dungeon, the dice of death are rolled in the same write.
func keep_worn(hero: SimActor, gold := 0, over := true, fallen: Variant = null) -> void:
	worn = hero.worn_items()
	if _path.is_empty():
		return
	var save := PlayerSave.load_file(_path)
	save.worn = worn
	if over:
		_bank(save, gold)
	if fallen != null:
		save.worn = worn.duplicate()
		DeathDice.die(save, fallen)
		worn = save.worn
	save.save_file(_path)


## `hero` won the run of `seed_value`: the next one comes, with what it wears now.
func win(hero: SimActor, gold := 0) -> void:
	seed_value = DungeonRun.seed_after(seed_value)
	worn = hero.worn_items()
	if _path.is_empty():
		return
	# Read again, to keep what was changed since, such as the options.
	var save := PlayerSave.load_file(_path)
	save.last_seed = seed_value
	save.worn = worn
	save.dungeons_won += 1
	_bank(save, gold)
	save.save_file(_path)


## A run has begun with what was bought for it: one purchase serves one run.
func use_potion() -> void:
	if _path.is_empty():
		return
	var save := PlayerSave.load_file(_path)
	if save.purse.potion:
		save.purse.potion = false
		save.save_file(_path)


static func _bank(save: PlayerSave, gold: int) -> void:
	save.purse.gold += gold
