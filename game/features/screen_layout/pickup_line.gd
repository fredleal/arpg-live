class_name PickupLine
extends Node
## Says in one short line what the hero has just picked up, while the list of worn items is not on
## the screen.

@export var world: World
@export var orders: HeroOrders
@export var notice: SaveNotice

## Off in the touch layout, which shows the list.
var listens := false
var _words := ItemText.new()
## The items that the hero wore after the last tick.
var _worn: Array = []


func _ready() -> void:
	world.ticked.connect(_on_tick)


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
				notice.say(tr("PICKED_UP") % _words.title(item))
	_worn = now
