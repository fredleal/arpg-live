class_name ClassLoot
extends RefCounted
## The file of the weapons of each class (`ClassWeapons`): its name is the name of the class.

const FOLDER := "res://features/loot/classes/"


## Without a file the class has no weapons, and none drops for it.
static func of(class_id: String) -> ClassWeapons:
	# Looked up in the list, so that a name can never lead to another file.
	if ResourceLoader.list_directory(FOLDER).has(class_id + ".tres"):
		return load(FOLDER + class_id + ".tres")
	return ClassWeapons.new()
