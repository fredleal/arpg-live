class_name HintMemory
extends RefCounted
## Which hints are over: the option `hints_done` of `PlayerSave`, a set of hints (`HintRules`).

const OPTION := "hints_done"


static func done(path: String) -> int:
	var kept: Variant = PlayerSave.load_file(path).options.get(OPTION)
	return int(kept) & HintRules.ALL if kept is float else 0


static func keep(done_set: int, path: String) -> void:
	var save := PlayerSave.load_file(path)
	save.options[OPTION] = done_set
	var error := save.save_file(path)
	if error != OK:
		push_warning("The hints were not saved: %s" % error_string(error))


## The button of the options that shows all hints again.
static func add_button(rows: MenuRows, path: String) -> void:
	var button := rows.add_button("Hints", "SHOW_HINTS", keep.bind(0, path))
	button.pressed.connect(button.set_text.bind("HINTS_AGAIN"))
