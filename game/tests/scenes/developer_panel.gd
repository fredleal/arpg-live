extends "res://features/prototype/prototype.gd"
## The prototype with the developer panel open, paused and with the ranges visible.


func _ready() -> void:
	super()
	# The panel is added once the scene is set up.
	_open_panel.call_deferred()


func _open_panel() -> void:
	# A build without the panel has none to open, and the game keeps running: nothing could unpause it.
	for panel: CanvasLayer in _world.find_children("*", "CanvasLayer", false, false):
		var developer := panel as DeveloperPanel
		_world.paused = true
		developer.get_node("Toggle").pressed.emit()
		developer.button("Ranges").button_pressed = true
