class_name SceneCatalog
## The test scenes that the start scene can open, read from the folder: a new one needs no code.

const FOLDER := "res://tests/scenes/"
const START_SCENE := FOLDER + "start.tscn"


## Names of the scenes, without the start scene.
static func names() -> PackedStringArray:
	# Unlike DirAccess, this also lists the original names in an exported build.
	return names_from(ResourceLoader.list_directory(FOLDER))


static func names_from(files: PackedStringArray) -> PackedStringArray:
	var result := PackedStringArray()
	for file in files:
		if file.get_extension() == "tscn" and FOLDER + file != START_SCENE:
			result.append(file.get_basename())
	result.sort()
	return result


## Only listed names are accepted, so text from the address cannot reach other files.
static func path_for(scene_name: String) -> String:
	if scene_name in names():
		return FOLDER + scene_name + ".tscn"
	return START_SCENE


## The value of `scene` in an address query such as `?scene=example`, or "" if there is none.
static func requested_name(query: String) -> String:
	for pair in query.trim_prefix("?").split("&", false):
		if pair.begins_with("scene="):
			return pair.trim_prefix("scene=").uri_decode()
	return ""
