extends "res://features/prototype/prototype.gd"
## The prototype with a copied situation opened again: paused at that moment, with the developer
## panel open. The text was copied from a fight in the web build.

const TEXT_FILE := "res://tests/recordings/copied_situation.json"


func _ready() -> void:
	super()
	# The panel is added once the scene is set up.
	_open_situation.call_deferred()


func _open_situation() -> void:
	var check := DataCheck.new()
	var situation := Situation.read(FileAccess.get_file_as_string(TEXT_FILE), check)
	var errors := check.errors
	if errors.is_empty():
		errors = _world.open(situation["recording"])
	for error in errors:
		push_error(error)
	for panel in _world.find_children("*", "CanvasLayer", false, false):
		panel.get_node("Toggle").pressed.emit()
