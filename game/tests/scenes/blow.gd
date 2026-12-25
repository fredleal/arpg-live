extends "res://tests/scenes/surround.gd"
## The blow all around against five enemies. It opens paused while the hero prepares it: press
## the button, Q or the gamepad once it has landed to strike again, or tap the floor to go on.

## Ticks of the preparation before the scene pauses.
const PREPARING_TICKS := 9


func _ready() -> void:
	super()
	_world.send(SimCommand.blow(_hero_id))
	_world.paused = false
	for tick in PREPARING_TICKS:
		_world.step()
	_world.paused = true
	var button: SkillButton = $Blow/Layer/Button
	button.pressed.connect(func() -> void: _world.paused = false)
