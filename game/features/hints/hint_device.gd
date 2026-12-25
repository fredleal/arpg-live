class_name HintDevice
extends RefCounted
## Which device the player uses, told by its last input, so that a hint names its control.

enum Kind { TOUCH, KEYS, PAD }

## A stick that moved less may only be loose.
const PUSH := 0.5


## Before any input: touch where the screen takes it.
static func first() -> Kind:
	return Kind.TOUCH if DisplayServer.is_touchscreen_available() else Kind.KEYS


static func of(event: InputEvent, current: Kind) -> Kind:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		return Kind.TOUCH
	var motion := event as InputEventJoypadMotion
	if event is InputEventJoypadButton or (motion and absf(motion.axis_value) > PUSH):
		return Kind.PAD
	# A touch also arrives as an emulated click.
	var clicked := event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION
	return Kind.KEYS if clicked or event is InputEventKey else current
