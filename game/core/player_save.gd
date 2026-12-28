class_name PlayerSave
extends RefCounted
## The player's data between visits, as JSON with a version number in `user://`, which a browser
## keeps across reloads. The format is in `docs/save.md`.

const PATH := "user://player.json"
## Far above any real save; a longer file is refused unread, so that reading stays quick.
const MAX_BYTES := 1_000_000
## One key for each part. A missing one starts empty.
const PARTS: Array[String] = [
	"options", "last_seed", "dungeons_won", "worn", "best_times", "run_times"
]

## Refused files that could not be moved beside. They are never written over.
static var _unmoved: Array[String] = []

## The name of each option and its value: true or false, a number or a text.
var options := {}
## Seed of the dungeon to play next.
var last_seed := 0
var dungeons_won := 0
## What the hero wears when it starts that dungeon.
var worn: Array[Item] = []
## Times from before version 5, some of one floor only: kept, never compared.
var best_times: Dictionary[int, int] = {}
## The shortest won run of all floors of each seed, in ticks.
var run_times: Dictionary[int, int] = {}
## Where `load_file` moved a file that it could not read, or "".
var set_aside := ""


## Never fails: a broken file, or one of a newer version, is moved beside and gives empty data.
static func load_file(path: String = PATH) -> PlayerSave:
	if not FileAccess.file_exists(path):
		return PlayerSave.new()
	var check := DataCheck.new()
	var save := _parse(_read_text(path, check), check)
	if check.errors.is_empty():
		return save
	var empty := PlayerSave.new()
	empty.set_aside = _move_beside(path)
	if empty.set_aside.is_empty():
		_unmoved.append(path)
	SaveNews.add(SaveNews.SET_ASIDE)
	push_warning("The saved data was set aside. %s" % "; ".join(check.errors))
	return empty


## A failure is also news for the player.
func save_file(path: String = PATH) -> Error:
	var error := ERR_FILE_CANT_WRITE if _unmoved.has(path) else _write(path)
	if error != OK:
		SaveNews.add(SaveNews.NOT_KEPT)
	return error


## Writes beside first: a full storage then leaves the old save whole.
func _write(path: String) -> Error:
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var data := {
		"version": newest(steps()),
		"options": options,
		"last_seed": last_seed,
		"dungeons_won": dungeons_won,
		"worn": LootData.write_worn(worn),
		"best_times": best_times,
		"run_times": run_times,
	}
	var text := JSON.stringify(data, "  ", false, true) + "\n"
	file.store_string(text)
	file.close()
	# A full disk can fail only at the close, which tells nothing: read it back.
	if FileAccess.get_file_as_string(path + ".new") != text:
		return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(path + ".new", path)


## Changes one option in the file and leaves the rest of it as it is.
static func keep_option(option: String, value: Variant, path: String = PATH) -> Error:
	var save := load_file(path)
	save.options[option] = value
	return save.save_file(path)


## One function for each change of the format: the first one turns version 1 into version 2.
## A step gets data that nothing checked yet, and does not set `version`.
static func steps() -> Array[Callable]:
	return [
		_add_worn, _add_best_times, _allow_bonuses, _add_run_times, _allow_bonuses, _allow_bonuses
	]


## Version 1 had no items.
static func _add_worn(data: Dictionary) -> Dictionary:
	return data.merged({"worn": []}, true)


## Version 2 kept no times.
static func _add_best_times(data: Dictionary) -> Dictionary:
	return data.merged({"best_times": {}}, true)


## Saves `ticks` of a whole run of `seed_value` when it is its best, and tells whether it is.
## Without a path nothing is kept.
static func keep_time(path: String, seed_value: int, ticks: int) -> bool:
	if path.is_empty():
		return false
	var save := load_file(path)
	if save.run_times.has(seed_value) and save.run_times[seed_value] <= ticks:
		return false
	save.run_times[seed_value] = ticks
	save.save_file(path)
	return true


## Version 3 had no bonuses on items: its data is valid as it is. The new version makes an older
## build see a newer file instead of a broken one. Version 5 had no attack on a weapon and
## version 6 no skill: the same.
static func _allow_bonuses(data: Dictionary) -> Dictionary:
	return data


## Version 4 kept one time for each seed, which does not say whether it is of a whole run.
static func _add_run_times(data: Dictionary) -> Dictionary:
	return data.merged({"run_times": {}}, true)


static func newest(all_steps: Array[Callable]) -> int:
	return all_steps.size() + 1


## `data` of an older version, changed step by step to the newest one. Its version is 1 or more.
static func upgrade(data: Dictionary, all_steps: Array[Callable]) -> Dictionary:
	var result := data
	for index in range(int(data["version"]) - 1, all_steps.size()):
		result = all_steps[index].call(result)
		result["version"] = index + 2
	return result


## The text of the file, or "" for one that is too large. Bytes that are no text print nothing.
static func _read_text(path: String, check: DataCheck) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		check.fail("save", "cannot be opened or is too large")
		return ""
	var printing := Engine.print_error_messages
	Engine.print_error_messages = false
	var text := file.get_buffer(file.get_length()).get_string_from_utf8()
	Engine.print_error_messages = printing
	return text


static func _parse(text: String, check: DataCheck) -> PlayerSave:
	# A broken text prints no error.
	var data: Variant = DataCheck.parse_json(text)
	# The engine writes some characters in a way that it cannot read, such as a vertical tab.
	if not data is Dictionary or DataCheck.parse_json(JSON.stringify(data)) == null:
		check.fail("save", "is not a JSON object")
		return null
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
	save.best_times = SaveTimes.read(data, "best_times", check)
	save.run_times = SaveTimes.read(data, "run_times", check)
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
