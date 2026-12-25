class_name PotionButton
extends CanvasLayer
## The button that drinks a potion, with the number of potions that are left. It is faded without
## any.

const FADED := Color(1, 1, 1, 0.45)

@export var orders: HeroOrders

@onready var _button: Button = $Drink


func _ready() -> void:
	_button.pressed.connect(_on_pressed)


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var hero := _hero()
	var left := hero.potions if hero != null else 0
	_button.text = tr("POTION_BUTTON") % left
	_button.modulate = FADED if left == 0 else Color.WHITE


## Null before a run begins, and in an opened run that does not have this actor.
func _hero() -> SimActor:
	return null if orders.world == null else orders.hero()


func _on_pressed() -> void:
	if _hero() != null and not orders.is_over():
		orders.drink()
