class_name PowerUpChoice
extends CanvasLayer
## Shows the offered power-ups of a world, one button each, and sends the choice. A tap, a click,
## the arrow keys with `Enter` and a gamepad choose, a moment after the cards appear (`DeafTime`).
## It decides nothing.

## Two short lines fit, also upright.
const BUTTON_SIZE := Vector2(640, 120)
## The cards that take no press yet are dim, and still easy to read.
const WAITING := Color(1, 1, 1, 0.5)

var _world: World
var _shown: Array[int] = []
var _deaf := DeafTime.new()

@onready var _shade: Control = $Shade
@onready var _rows: MenuRows = $Shade/Center/Rows


func follow(world: World) -> void:
	_world = world
	_world.ticked.connect(func(_events: Array[SimEvent]) -> void: refresh())
	refresh()


func _process(delta: float) -> void:
	advance(delta)


## Lets this much time pass for the cards.
func advance(seconds: float) -> void:
	_deaf.advance(seconds)
	_dim_cards()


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
	_deaf.restart()
	_dim_cards()
	(_rows.get_child(1) as Button).grab_focus()


func _add_card(number: int) -> void:
	var card := _world.simulation.power_ups.deck.cards[number - 1]
	var hero := PowerUpRules.HERO
	var choose := func() -> void: _world.send(SimCommand.choose(hero, number))
	var text := "POWER_" + card.title.to_upper()
	var button := _rows.add_button("Card%d" % number, text, Callable())
	_deaf.watch(button, choose)
	button.custom_minimum_size = BUTTON_SIZE
	button.add_theme_font_size_override("font_size", 30)


func _dim_cards() -> void:
	var shade_of_cards := Color.WHITE if _deaf.is_over() else WAITING
	for each: Node in _rows.find_children("*", "Button", false, false):
		(each as Button).modulate = shade_of_cards
