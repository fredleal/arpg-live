class_name AnyPress
## Tells the test scenes that open paused when to go on: a click, a tap, a key, a button or a stick.


## A key still held from the menu repeats itself: that does not count.
static func is_new(event: InputEvent) -> bool:
	return event.is_pressed() and not event.is_echo()
