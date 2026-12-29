class_name PotionButton
extends CanvasLayer
## The button that drinks a potion, with the number of potions that are left. It is faded without
## any. It answers a touch of any finger, so that it also works while another one holds the floor.

const FADED := Color(1, 1, 1, 0.45)
const SLOT_FONT := 14
const SLOT_STATES: Array[String] = ["normal", "hover", "pressed"]

@export var orders: HeroOrders

## A slot of the bar: a flask with the count, and the key under it.
var slot := false:
	set(on):
		if on != slot:
			slot = on
			_style_slot()
## The slot of a touch screen: round, larger and without a letter.
var rounded := false:
	set(on):
		if on != rounded:
			rounded = on
			if slot:
				_style_slot()
var _device := HintDevice.first()
## The normal size of the text of the round button, to put it back.
var _round_font := 0

@onready var _button: Button = $Drink


func _ready() -> void:
	# `pressed` of a Godot button only knows the first finger.
	_button.gui_input.connect(_on_input)
	_button.draw.connect(_draw_slot)


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var hero := _hero()
	var left := hero.potions if hero != null else 0
	var key := ControlKeys.of(_device, "F", "LB")
	var text := tr("POTION_BUTTON") % left
	_button.text = text if key.is_empty() else "%s\n%s" % [text, key]
	if slot:
		_button.text = "\n%d" % left
		# The option of larger text writes its own size on every change: a slot keeps one size.
		_button.add_theme_font_size_override("font_size", roundi(SLOT_FONT * _scale()))
	_button.modulate = FADED if left == 0 else Color.WHITE


func _style_slot() -> void:
	if not slot:
		for state: String in SLOT_STATES:
			_button.remove_theme_stylebox_override(state)
		_button.remove_theme_constant_override("line_spacing")
		TextSize.give_back(_button, _round_font)
		_round_font = 0
		return
	if _round_font == 0:
		_round_font = _button.get_meta(TextSize.META, _button.get_theme_font_size("font_size"))
	var box := StyleBoxFlat.new()
	box.bg_color = SlotFace.GROUND
	box.border_color = SlotFace.GOLD
	box.set_border_width_all(1)
	box.set_corner_radius_all(64 if rounded else 0)
	for state: String in SLOT_STATES:
		_button.add_theme_stylebox_override(state, box)
	_button.add_theme_constant_override("line_spacing", -4)


## The flask and the letter of the key, which the text of a button cannot place.
func _draw_slot() -> void:
	if not slot:
		return
	var scale := _scale()
	var middle := Vector2(_button.size.x / 2, 17 * scale)
	_button.draw_circle(middle, 8 * scale, HeroHealth.BLOOD)
	var neck := Rect2(middle - Vector2(3, 14) * scale, Vector2(6, 7) * scale)
	_button.draw_rect(neck, HeroHealth.BONE)
	if rounded:
		return
	var key := ControlKeys.of(_device, "F", "LB")
	var font := _button.get_theme_default_font()
	var under := Vector2(0, _button.size.y + 15)
	_button.draw_string(font, under, key, HORIZONTAL_ALIGNMENT_CENTER, _button.size.x, 13)


## How much larger than a slot of the bar it is.
func _scale() -> float:
	return _button.size.x / ComputerPlaces.SLOT if rounded else 1.0


## Null before a run begins, and in an opened run that does not have this actor.
func _hero() -> SimActor:
	return null if orders.world == null else orders.hero()


func _on_input(event: InputEvent) -> void:
	if not SkillButton.is_press(event):
		return
	if _hero() != null and not orders.is_over():
		orders.drink()
	if event is InputEventScreenTouch:
		_button.accept_event()
