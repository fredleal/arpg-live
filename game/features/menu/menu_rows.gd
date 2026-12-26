class_name MenuRows
extends VBoxContainer
## The texts and buttons of one screen of the menu, one under another.

const SELECTED: StyleBox = preload("res://core/selected.tres")
## Large enough to tap on a phone.
const BUTTON_SIZE := Vector2(480, 80)


## Removes everything, at once: a new button may take the name of an old one.
func clear() -> void:
	for each: Node in get_children():
		remove_child(each)
		each.queue_free()


## `text` may be a key of `texts.csv`: it then follows the language.
func add_text(text: String, size_of_font: int = 40) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size_of_font)
	add_child(label)
	return label


func add_button(button_name: String, text: String, pressed: Callable) -> Button:
	return add_to(self, button_name, text, pressed)


## A button of this menu in `parent`, such as a grid among the rows.
static func add_to(parent: Node, button_name: String, text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 36)
	button.add_theme_stylebox_override("focus", SELECTED)
	# Without one, the caller watches the button itself, such as with `DeafTime`.
	if pressed.is_valid():
		button.pressed.connect(pressed)
	parent.add_child(button)
	return button
