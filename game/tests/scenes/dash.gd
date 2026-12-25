extends "res://tests/scenes/brute.gd"
## The dash against the slam of the brute. It opens paused while the brute prepares: dash out of
## the warning with the button, Shift or the gamepad, or tap the floor to go on.


func _ready() -> void:
	super()
	var button: SkillButton = $Dash/Layer/Button
	button.pressed.connect(func() -> void: _world.paused = false)
