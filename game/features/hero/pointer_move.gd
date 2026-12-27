class_name PointerMove
extends Node
## Turns a click or a tap into an order: attack, take an item, open a chest, or move to the floor.
## Holding a press on the floor follows.
## A tap arrives here too: Godot emulates the left mouse button from touch.

## A shorter press that stays in place is one click: one order, even while the camera moves.
const HOLD_SECONDS := 0.2
## In screen units. A pointer that moved further is dragging.
const DRAG_DISTANCE := 16.0
## In meters. A smaller change of destination is not sent again.
const MIN_CHANGE := 0.05
## In meters, above the floor: where a tap on a target is aimed.
const BODY_HEIGHT := 0.8
## In meters above the floor: where a tap on an item is aimed.
const ITEM_HEIGHT := 0.1
## In meters on screen, around the body or the item. About 47 px across on a phone 390 px wide.
const TAP_RADIUS := 1.5

@export var camera: Camera3D
@export var orders: HeroOrders
## With walls on the screen, a tap on one must not reach the floor behind it.
@export var floor_view: FloorView
## Holds a press that stays on an enemy. Without it the press attacks at once.
@export var heavy: HeroHeavy
## With it, a finger is its business: the emulated mouse of a touch is not listened to.
@export var fingers: TouchMoves

var _held := false
var _following := false
var _held_seconds := 0.0
var _pressed_at: Vector2
var _pointer: Vector2
var _sent: Vector2


func _unhandled_input(event: InputEvent) -> void:
	handle(event)


func _process(delta: float) -> void:
	advance(delta)


func handle(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if fingers and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		if not button.pressed and heavy:
			heavy.release(&"pointer")
		if orders.is_over():
			release()
			return
		# A press that attacks, takes or opens is not held: following would cancel that order.
		var at := button.position
		_held = button.pressed and not (_attack(at) or _take(at) or _open(at))
		if _held:
			_press(button.position)
	elif motion and _held:
		_pointer = motion.position
		_following = _following or _pointer.distance_to(_pressed_at) > DRAG_DISTANCE


## A finger that went down and up in place: attacks, takes or opens what is there, else walks.
func tap(at: Vector2) -> void:
	# A tap is over at once: only the large button holds the charged attack of a finger.
	if not orders.is_over() and not (_attack(at, false) or _take(at) or _open(at)):
		_send(_point_at(at))


## Whether a press on the floor is down.
func is_held() -> bool:
	return _held


## Forgets a press that is still held.
func release() -> void:
	_held = false
	if fingers:
		fingers.release()


func advance(delta: float) -> void:
	if _held and orders.is_over():
		release()
	if not _held:
		return
	_held_seconds += delta
	_following = _following or _held_seconds >= HOLD_SECONDS
	if _following:
		var point := _point_at(_pointer)
		if point.distance_to(_sent) > MIN_CHANGE:
			_send(point)


## Attacks the target closest to this point of the screen, if one is close enough.
func _attack(at: Vector2, holds := true) -> bool:
	var closest: SimActor = null
	var best := _tap_pixels()
	for target: SimActor in orders.targets():
		var distance := _screen_distance(target.position, BODY_HEIGHT, at)
		if distance <= best:
			closest = target
			best = distance
	if closest and not (holds and heavy and heavy.press(&"pointer", _bound(closest.id))):
		orders.attack(closest.id)
	return closest != null


## Takes the item closest to this point of the screen, if one is close enough.
func _take(at: Vector2) -> bool:
	var closest: FloorItem = null
	var best := _tap_pixels()
	for found: FloorItem in orders.items():
		var distance := _screen_distance(found.position, ITEM_HEIGHT, at)
		if distance <= best:
			closest = found
			best = distance
	if closest:
		orders.take(closest.id)
	return closest != null


## Opens the chest closest to this point of the screen, if one is close enough.
func _open(at: Vector2) -> bool:
	var closest: Chest = null
	var best := _tap_pixels()
	for chest: Chest in orders.shut_chests():
		var distance := _screen_distance(chest.position, ITEM_HEIGHT, at)
		if distance <= best:
			closest = chest
			best = distance
	if closest:
		orders.open(closest.id)
	return closest != null


## Gives the actor of this id, as long as the run is the same.
func _bound(actor_id: int) -> Callable:
	return orders.world.simulation.actor.bind(actor_id)


## The camera is orthographic: one meter is as many pixels everywhere.
func _tap_pixels() -> float:
	return TAP_RADIUS * camera.get_viewport().get_visible_rect().size.y / camera.size


func _screen_distance(on_floor: Vector2, height: float, at: Vector2) -> float:
	var point := Vector3(on_floor.x, height, on_floor.y)
	return camera.unproject_position(point).distance_to(at)


func _press(at: Vector2) -> void:
	_pressed_at = at
	_pointer = at
	_following = false
	_held_seconds = 0.0
	_send(_point_at(at))


func _send(point: Vector2) -> void:
	_sent = point
	orders.move_to(point)


func _point_at(on_screen: Vector2) -> Vector2:
	if floor_view:
		return floor_view.point_under(camera, on_screen)
	return FloorPoint.under(camera, on_screen)
