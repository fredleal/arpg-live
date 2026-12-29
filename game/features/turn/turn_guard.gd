class_name TurnGuard
extends CanvasLayer
## What happens when the screen turns between upright and wide: the fight waits for the thumbs and
## a finger that was down walks no further. The pause and the options of an upright screen say that
## the game can be played wide.

## In seconds. How long the run waits after a turn.
const HOLD := 1.0

@export var world: World
@export var orders: HeroOrders
@export var pointer: PointerMove

## Only a screen that is touched can be turned in the hand.
var touch := DisplayServer.is_touchscreen_available()

var _upright := false
var _seen := false


func _ready() -> void:
	get_viewport().size_changed.connect(_look)
	_look()


## A screen of this size is on. A turn is a change between taller than wide and not.
func see(screen: Vector2) -> void:
	var upright := screen.y > screen.x
	if _seen and upright != _upright:
		_turned()
	_upright = upright
	_seen = true


## Adds the line about playing wide to `rows`, where it is news.
func add_tip(rows: MenuRows) -> void:
	if touch and _upright:
		rows.add_text("TURN_TIP", 24).name = "TurnTip"


func _look() -> void:
	see(get_viewport().get_visible_rect().size)


func _turned() -> void:
	var held := pointer.is_held()
	pointer.release()
	if _is_over():
		return
	var hero := orders.hero()
	# Also without a held press: a browser may lift the finger before the new size arrives.
	if held or hero.order == SimActor.Order.MOVE:
		orders.move_to(hero.position)
	world.hold(HOLD)


func _is_over() -> bool:
	return orders.world == null or orders.hero() == null or orders.is_over()
