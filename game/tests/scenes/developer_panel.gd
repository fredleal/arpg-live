extends "res://features/prototype/prototype.gd"
## The prototype with the developer panel open, paused, with an added enemy and the
## ranges visible. An ignored command and three example errors fill the log.


func _ready() -> void:
	super()
	# The panel is added once the scene is set up.
	_open_panel.call_deferred()


func _open_panel() -> void:
	# A build without the panel has none to open, and the game keeps running: nothing could unpause it.
	for panel: CanvasLayer in _world.find_children("*", "CanvasLayer", false, false):
		var developer := panel as DeveloperPanel
		_world.paused = true
		_world.send(SimCommand.add_actor(Fight.ENEMY_STATS, Vector2(-4, -3), _fight.hero_id))
		# No actor 9: the tick ignores this.
		_world.send(SimCommand.move(9, Vector2.ZERO))
		_world.step()
		# Added to the log by hand: a real error would fail the smoke test.
		for number in 3:
			_world.history.add_error("error", "example %d" % (number + 1))
		developer.get_node("Toggle").pressed.emit()
		developer.button("Ranges").button_pressed = true
