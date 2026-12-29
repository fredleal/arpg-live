class_name PickupLine
extends Node
## Says in one short line, above the bar, what the hero has just picked up, while the list of worn
## items is not on the screen.

## In seconds.
const SHOWN_FOR := 4.0

@export var world: World
@export var orders: HeroOrders

## Off outside a fight, and in scenes without the layout of a screen, which show the list.
var listens := false
var _left := 0.0
var _words := ItemText.new()
## The items that the hero wore after the last tick.
var _worn: Array = []

@onready var _line: Label = $Line


func _ready() -> void:
	world.ticked.connect(_on_tick)


func _process(delta: float) -> void:
	_left -= delta
	_line.visible = listens and _left > 0.0


func _on_tick(events: Array[SimEvent]) -> void:
	var hero := orders.hero() if orders.world != null else null
	if hero == null:
		return
	var found := events.any(
		func(e: SimEvent) -> bool: return e.kind == SimEvent.Kind.FIND and e.actor == hero.id
	)
	var now := hero.worn.values()
	if found and listens:
		for item: Item in now:
			if item not in _worn:
				_say(tr("PICKED_UP") % _words.title(item))
	_worn = now


func _say(text: String) -> void:
	_line.text = text
	_line.visible = true
	_left = SHOWN_FOR
