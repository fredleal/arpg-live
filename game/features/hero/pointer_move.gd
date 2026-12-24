class_name PointerMove
extends Node
## Turns a click or a tap into an order: attack a target, or move to the floor. Holding follows.
## A tap arrives here too: Godot emulates the left mouse button from touch.

## A shorter press that stays in place is one click: one order, even while the camera moves.
const HOLD_SECONDS := 0.2
## In screen units. A pointer that moved further is dragging.
const DRAG_DISTANCE := 16.0
## In meters. A smaller change of destination is not sent again.
const MIN_CHANGE := 0.05
## In meters, above the floor: where a tap on a target is aimed.
const BODY_HEIGHT := 0.8
## In meters on screen, around the body. About 47 px across on a phone 390 px wide.
const TAP_RADIUS := 1.5

@export var camera: Camera3D
@export var orders: HeroOrders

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
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		# A press that attacks is not held: following the pointer would cancel the attack.
		_held = button.pressed and not _attack(button.position)
		if _held:
			_press(button.position)
	elif motion and _held:
		_pointer = motion.position
		_following = _following or _pointer.distance_to(_pressed_at) > DRAG_DISTANCE


## Forgets a press that is still held.
func release() -> void:
	_held = false


func advance(delta: float) -> void:
	if not _held:
		return
	_held_seconds += delta
	_following = _following or _held_seconds >= HOLD_SECONDS
	if _following:
		var point := floor_point(camera, _pointer)
		if point.distance_to(_sent) > MIN_CHANGE:
			_send(point)


## The point of the floor (y = 0) under a point of the screen, for a camera that looks down.
static func floor_point(from: Camera3D, on_screen: Vector2) -> Vector2:
	var origin := from.project_ray_origin(on_screen)
	var normal := from.project_ray_normal(on_screen)
	var hit := origin - normal * (origin.y / normal.y)
	return Vector2(hit.x, hit.z)


## Attacks the target closest to this point of the screen, if one is close enough.
func _attack(at: Vector2) -> bool:
	var closest: SimActor = null
	# The camera is orthographic: one meter is as many pixels everywhere.
	var best := TAP_RADIUS * camera.get_viewport().get_visible_rect().size.y / camera.size
	for target: SimActor in orders.targets():
		var body := Vector3(target.position.x, BODY_HEIGHT, target.position.y)
		var distance := camera.unproject_position(body).distance_to(at)
		if distance <= best:
			closest = target
			best = distance
	if closest:
		orders.attack(closest.id)
	return closest != null


func _press(at: Vector2) -> void:
	_pressed_at = at
	_pointer = at
	_following = false
	_held_seconds = 0.0
	_send(floor_point(camera, at))


func _send(point: Vector2) -> void:
	_sent = point
	orders.move_to(point)
