class_name HeroClasses
extends RefCounted
## The classes of hero, read from the folder: a new one needs no code.

## The class of a run that names none, or one that does not exist.
const WARRIOR := "warrior"

## Tests read their own classes from another folder.
static var folder := "res://features/classes/"


static func named(name: String) -> HeroClass:
	# Looked up in the list, so that a name can never lead to another file.
	var files := ResourceLoader.list_directory(folder)
	if files.has(name + ".tres"):
		return load(folder + name + ".tres")
	return load(folder + WARRIOR + ".tres")


## The classes that the player can choose, the easiest first.
static func playable() -> Array[HeroClass]:
	var files := ResourceLoader.list_directory(folder)
	files.sort()
	var found: Array[HeroClass] = []
	for file: String in files:
		if file.get_extension() == "tres":
			found.append(load(folder + file))
	found.sort_custom(
		func(one: HeroClass, other: HeroClass) -> bool: return one.difficulty < other.difficulty
	)
	return only_playable(found)


static func only_playable(classes: Array[HeroClass]) -> Array[HeroClass]:
	return classes.filter(func(each: HeroClass) -> bool: return each.playable)


## The class that `?class=` of an address query asks for.
static func in_query(query: String) -> HeroClass:
	return named(BrowserAddress.parameter(query, "class"))
