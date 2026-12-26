class_name DeafTime
extends RefCounted
## How long a screen that appears by itself takes no choice, so that a player who is still
## attacking reads it first. A press counts only if it starts after that time. It belongs to the
## screen: the rules of the game know nothing of it.

const SECONDS := 0.5

var _left := 0.0


func restart() -> void:
	_left = SECONDS


func advance(seconds: float) -> void:
	_left -= seconds


func is_over() -> bool:
	return _left <= 0.0


## Calls `accept` when `button` takes a press that started after the time was over.
func watch(button: Button, accept: Callable) -> void:
	# Not `disabled`: a disabled button still remembers a press, and takes its release later.
	var started_late := [false]
	button.button_down.connect(func() -> void: started_late[0] = is_over())
	button.pressed.connect(
		func() -> void:
			if started_late[0]:
				accept.call()
	)
