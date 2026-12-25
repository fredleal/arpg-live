class_name PlayerSave
extends RefCounted
## The player's data between visits, as JSON with a version number in `user://`, which a browser
## keeps across reloads. The format is in `docs/save.md`.

const PATH := "user://player.json"
## One key for each part. A missing one starts empty.
const PARTS: Array[String] = ["options", "last_seed", "dungeons_won", "worn"]

## The name of each option and its value: true or false, a number or a text.
var options := {}
## Seed of the dungeon to play next.
var last_seed := 0
var dungeons_won := 0
## What the hero wears when it starts that dungeon.
var worn: Array[Item] = []
## Where `load_file` moved a file that it could not read, or "".
var set_aside := ""


## Never fails: a broken file, or one of a newer version, is moved beside and gives empty data.
static func load_file(path: String = PATH) -> PlayerSave:
	if not FileAccess.file_exists(path):
		return PlayerSave.new()
	var check := DataCheck.new()
	var save := _parse(FileAccess.get_file_as_string(path), check)
	if check.errors.is_empty():
		return save
	var empty := PlayerSave.new()
	empty.set_aside = _move_beside(path)
	push_warning("The saved data was set aside. %s" % "; ".join(check.errors))
	return empty


func save_file(path: String = PATH) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var data := {
		"version": newest(steps()),
		"options": options,
		"last_seed": last_seed,
		"dungeons_won": dungeons_won,
		"worn": LootData.write_worn(worn),
	}
	file.store_string(JSON.stringify(data, "  ", false, true) + "\n")
	return file.get_error()


## One function for each change of the format: the first one turns version 1 into version 2.
## A step gets data that nothing checked yet, and does not set `version`.
static func steps() -> Array[Callable]:
	return [_add_worn, _allow_bonuses]


## Version 1 had no items.
static func _add_worn(data: Dictionary) -> Dictionary:
	return data.merged({"worn": []}, true)


## Version 2 had no bonuses on items: its data is valid as it is. The new version makes an older
## build see a newer file instead of a broken one.
static func _allow_bonuses(data: Dictionary) -> Dictionary:
	return data


static func newest(all_steps: Array[Callable]) -> int:
	return all_steps.size() + 1


## `data` of an older version, changed step by step to the newest one. Its version is 1 or more.
static func upgrade(data: Dictionary, all_steps: Array[Callable]) -> Dictionary:
	var result := data
	for index in range(int(data["version"]) - 1, all_steps.size()):
		result = all_steps[index].call(result)
		result["version"] = index + 2
	return result


static func _parse(text: String, check: DataCheck) -> PlayerSave:
	# Unlike `JSON.parse_string`, this prints no error for a broken text.
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		check.fail("save", "is not a JSON object")
		return null
	var data: Dictionary = json.data
	var version := check.integer(data, "version", "save")
	if version < 1 or version > newest(steps()):
		check.fail("save", "version %d is unknown" % version)
		return null
	return _read(upgrade(data, steps()), check)


static func _read(data: Dictionary, check: DataCheck) -> PlayerSave:
	check.object(data, "save", ["version"], PARTS)
	var save := PlayerSave.new()
	save.options = _read_options(data.get("options", {}), check)
	save.last_seed = check.integer(data, "last_seed", "save")
	check.at_least(data, "dungeons_won", 0, "save")
	save.dungeons_won = check.integer(data, "dungeons_won", "save")
	if data.has("worn"):
		save.worn = LootData.read_worn(check.list(data, "worn", "save"), "worn", check)
	return save


static func _read_options(value: Variant, check: DataCheck) -> Dictionary:
	if not value is Dictionary:
		check.fail("save", "'options' must be an object")
		return {}
	for key: String in value:
		if not (value[key] is bool or value[key] is float or value[key] is String):
			check.fail("options", "'%s' must be true or false, a number or a text" % key)
	return value


## Returns the new path. It never writes over a file that was set aside before.
static func _move_beside(path: String) -> String:
	var number := 1
	while FileAccess.file_exists("%s.%d.old" % [path, number]):
		number += 1
	var target := "%s.%d.old" % [path, number]
	return target if DirAccess.rename_absolute(path, target) == OK else ""
