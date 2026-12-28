class_name AbilityBook
extends RefCounted
## The abilities that data can name: the files of fixed folders, so that no path comes from data.

const FOLDERS: Array[String] = ["res://features/abilities", "res://tests/abilities"]

## The skills that a rare weapon puts in the place of another of the same command.
const VARIANTS := "res://features/loot/skills"


## Null for a name that no file of `VARIANTS` has.
static func variant(name: String) -> CommandAbility:
	var file := name + ".tres"
	if file not in ResourceLoader.list_directory(VARIANTS):
		return null
	return load(VARIANTS.path_join(file)) as CommandAbility


## Null for a name that no file of the folders has.
static func find(name: String) -> CommandAbility:
	for folder: String in FOLDERS:
		var file := name + ".tres"
		if file not in ResourceLoader.list_directory(folder):
			continue
		var found := load(folder.path_join(file)) as CommandAbility
		if found != null and found.command_name() == name:
			return found
	return null
