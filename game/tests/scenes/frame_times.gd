extends "res://features/prototype/prototype.gd"
## The prototype running with the developer panel open, to show the time per frame and per tick.


func _ready() -> void:
	super()
	# The panel is added once the scene is set up.
	_open_panel.call_deferred()


func _open_panel() -> void:
	for panel: CanvasLayer in _world.find_children("*", "CanvasLayer", false, false):
		(panel as DeveloperPanel).get_node("Toggle").pressed.emit()
