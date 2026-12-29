class_name SaveFiles
extends RefCounted
## What is done to the file of a save before and after it is understood (`PlayerSave`).


## The text of the file, or "" for one that is too large. Bytes that are no text print nothing.
static func read_text(path: String, limit: int, check: DataCheck) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > limit:
		check.fail("save", "cannot be opened or is too large")
		return ""
	var printing := Engine.print_error_messages
	Engine.print_error_messages = false
	var text := file.get_buffer(file.get_length()).get_string_from_utf8()
	Engine.print_error_messages = printing
	return text


## Returns the new path. It never writes over a file that was set aside before.
static func move_beside(path: String) -> String:
	var number := 1
	while FileAccess.file_exists("%s.%d.old" % [path, number]):
		number += 1
	var target := "%s.%d.old" % [path, number]
	return target if DirAccess.rename_absolute(path, target) == OK else ""
