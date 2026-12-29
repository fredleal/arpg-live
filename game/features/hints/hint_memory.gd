class_name HintMemory
extends RefCounted
## How far each hint is learned, in the options of `PlayerSave`: how often the player closed it,
## or `LEARNED` once they did what it says. The end of a run changes nothing.

## Closed so often, a hint is over.
const LEARNED := 2
const PREFIX := "hint_"


## By the id of a hint (`HintRules`).
static func load_times(path: String) -> Dictionary:
	var times := {}
	var options := PlayerSave.load_file(path).options
	for option: String in options:
		var kept: Variant = options[option]
		# `hints_done` of older versions was also set by the end of a run.
		if option.begins_with(PREFIX) and kept is float:
			times[option.trim_prefix(PREFIX)] = int(kept)
	return times


static func keep(id: String, times: int, path: String) -> void:
	var error := PlayerSave.keep_option(PREFIX + id, times, path)
	if error != OK:
		push_warning("The hints were not saved: %s" % error_string(error))


static func forget(path: String) -> void:
	for id: String in load_times(path):
		keep(id, 0, path)


## The button of the options that shows all hints again.
static func add_button(parent: Node, path: String) -> void:
	var button := MenuRows.add_to(parent, "Hints", "SHOW_HINTS", forget.bind(path))
	button.pressed.connect(button.set_text.bind("HINTS_AGAIN"))
