class_name LicenseList
extends ScrollContainer
## The notices of `LicenseTexts`. A finger drags them and the wheel turns them; keys and the gamepad
## scroll them while they have the focus, and at an end move on to the buttons.

## In pixels a second.
const SPEED := 900.0
const FONT_SIZE := 22


func _init() -> void:
	name = "Licenses"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	focus_mode = Control.FOCUS_ALL
	add_theme_stylebox_override("focus", MenuRows.SELECTED)
	draw_focus_border = true
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 32)
	add_child(column)
	for text: String in LicenseTexts.all():
		column.add_child(_label(text))


func _process(delta: float) -> void:
	var way := Input.get_axis("ui_up", "ui_down")
	# Writing the position, even the same one, ends a drag of a finger.
	if has_focus() and not is_zero_approx(way):
		scroll_vertical += roundi(way * SPEED * delta)


func _gui_input(event: InputEvent) -> void:
	for way: Array in [["ui_up", -1.0], ["ui_down", 1.0]]:
		if event.is_action_pressed(way[0], true) and keeps(way[1]):
			accept_event()


## Whether there is more to read that `way`, -1.0 up or 1.0 down.
func keeps(way: float) -> bool:
	var bar := get_v_scroll_bar()
	return bar.value > 0.0 if way < 0.0 else bar.value + bar.page < bar.max_value


static func _label(text: String) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	# Last, so that it is shaped once.
	label.text = text
	return label
