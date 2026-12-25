class_name SeedPad
extends GridContainer
## Enters the seed of a dungeon with buttons, so that touch and a gamepad can, or with the digits
## of a keyboard, after which `Enter` starts it.

signal chosen(seed_value: int)

const KEY_SIZE := Vector2(156, 80)

var _digits := ""
var _shown: Label


## Shows what is entered in `shown`.
func _init(shown: Label) -> void:
	_shown = shown
	columns = 3
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _ready() -> void:
	for digit in range(1, 10):
		_add_key(str(digit), str(digit), type.bind(str(digit)))
	_add_key("Erase", "<", erase)
	_add_key("0", "0", type.bind("0"))
	_add_key("Start", "START", func() -> void: chosen.emit(_digits.to_int()))
	_show()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed:
		return
	if key.keycode == KEY_BACKSPACE:
		erase()
	elif key.keycode >= KEY_0 and key.keycode <= KEY_9:
		type(str(key.keycode - KEY_0))
	elif key.keycode >= KEY_KP_0 and key.keycode <= KEY_KP_9:
		type(str(key.keycode - KEY_KP_0))
	else:
		return
	# `Enter` presses the selected button: after typing, that has to be this one.
	(get_node("Start") as Button).grab_focus()


## A digit that would make the seed too large for a recording does nothing.
func type(digit: String) -> void:
	var longer := (_digits + digit).to_int()
	if _digits.length() < 10 and longer <= DungeonRun.MAX_SEED:
		_digits = str(longer)
		_show()


func erase() -> void:
	_digits = _digits.left(-1)
	_show()


func _show() -> void:
	_shown.text = tr("SEED") % _digits.to_int()


func _add_key(key_name: String, text: String, pressed: Callable) -> void:
	MenuRows.add_to(self, key_name, text, pressed).custom_minimum_size = KEY_SIZE
