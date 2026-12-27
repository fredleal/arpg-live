extends "res://tests/scenes/power_ups.gd"
## The cards of a power-up while they take no choice yet, held there for the screenshot.


func _ready() -> void:
	super()
	($PowerUpChoice as PowerUpChoice).set_process(false)
