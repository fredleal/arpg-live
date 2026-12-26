class_name BuildVersion
## Which commit a build was made from.

## `task export` writes the commit here.
const FILE := "res://version.txt"


## "editor" without an export.
static func commit() -> String:
	var text := FileAccess.get_file_as_string(FILE).strip_edges()
	return text if text else "editor"
