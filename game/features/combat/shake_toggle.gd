class_name ShakeToggle
extends CheckButton
## Lets the player turn the shake of the camera on and off. Any screen can show one.

## Tests use another file, so that they keep the choice of the player.
@export var choice_path := PlayerSave.PATH


func _ready() -> void:
	text = "CAMERA_SHAKE"
	set_pressed_no_signal(ShakeChoice.is_on(choice_path))
	toggled.connect(func(on: bool) -> void: ShakeChoice.keep(on, choice_path))
