class_name GameVersion
extends RefCounted
## Which version of the game this is: the commit that was exported, or "editor" from the source.

## `task export` writes the commit here.
const FILE := "res://version.txt"


static func commit() -> String:
	var written := FileAccess.get_file_as_string(FILE).strip_edges()
	return written if written else "editor"
