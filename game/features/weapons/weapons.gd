class_name Weapons
extends RefCounted
## The weapons the hero can choose, read from the folder: a new one needs no code.

const FOLDER := "res://features/weapons/"


## In the order of their file names.
static func all() -> Array[Weapon]:
	var found: Array[Weapon] = []
	# Unlike DirAccess, this also lists the original names in an exported build.
	var files := ResourceLoader.list_directory(FOLDER)
	files.sort()
	for file: String in files:
		if file.get_extension() == "tres":
			found.append(load(FOLDER + file))
	return found
