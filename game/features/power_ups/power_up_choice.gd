class_name PowerUpChoice
extends CanvasLayer
## Shows the offered power-ups of a world, one button each, and sends the choice. A tap, a click,
## the arrow keys with `Enter` and a gamepad choose. It decides nothing.

## Two short lines fit, also upright.
const BUTTON_SIZE := Vector2(640, 120)
## Before the cards can be taken, so that a press meant for the fight takes none.
const READ_SECONDS := 0.5

var _world: World
var _shown: Array[int] = []

@onready var _shade: Control = $Shade
@onready var _rows: MenuRows = $Shade/Center/Rows


func follow(world: World) -> void:
	_world = world
	_world.ticked.connect(func(_events: Array[SimEvent]) -> void: refresh())
	refresh()


func refresh() -> void:
	var offered := _world.simulation.power_ups.offered
	_shade.visible = not offered.is_empty()
	if offered == _shown:
		return
	_shown = offered.duplicate()
	_rows.clear()
	if _shown.is_empty():
		return
	_rows.add_text("POWER_CHOOSE")
	for number: int in _shown:
		_add_card(number)
	(_rows.get_child(1) as Button).grab_focus()
	get_tree().create_timer(READ_SECONDS).timeout.connect(_allow)


func _allow() -> void:
	for button: Button in _rows.find_children("*", "Button", false, false):
		button.disabled = false


func _add_card(number: int) -> void:
	var card := _world.simulation.power_ups.deck.cards[number - 1]
	var hero := PowerUpRules.HERO
	var choose := func() -> void: _world.send(SimCommand.choose(hero, number))
	var text := "POWER_" + card.title.to_upper()
	var button := _rows.add_button("Card%d" % number, text, choose)
	button.disabled = true
	button.custom_minimum_size = BUTTON_SIZE
	button.add_theme_font_size_override("font_size", 30)
