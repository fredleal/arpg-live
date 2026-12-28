class_name PotionButton
extends CanvasLayer
## The button that drinks a potion, with the number of potions that are left. It is faded without
## any. It answers a touch of any finger, so that it also works while another one holds the floor.

const FADED := Color(1, 1, 1, 0.45)

@export var orders: HeroOrders

var _device := HintDevice.first()

@onready var _button: Button = $Drink


func _ready() -> void:
	# `pressed` of a Godot button only knows the first finger.
	_button.gui_input.connect(_on_input)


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
	_button.modulate = FADED if left == 0 else Color.WHITE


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
