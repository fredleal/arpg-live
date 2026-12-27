class_name ActionMove
extends Node
## Turns keys, gamepad buttons and a stick into orders, through the actions of the input map:
## walk the way they point, attack, open or take, or drink a potion. The last order wins:
## after another one, such as a click, a direction held since before says nothing until it changes.

## In meters. How far ahead of the hero a destination is put, unless a wall is closer.
const AHEAD := 1.0
## In meters. With less than this left to walk, the destination moves ahead again.
const REFILL := 0.5
## A smaller change of direction, such as the shaking of a thumb, is not sent again.
const TURN := PI / 36
## In meters. A smaller change of destination is not sent again.
const MIN_CHANGE := 0.05
## In screen units. Any length gives the same direction: the camera is orthographic.
const PROBE := 100.0
## In meters. Without an enemy this close, the attack button opens or takes instead.
const NEAR := 4.0
const CHOICE: AttackChoice = preload("res://features/hero/attack_choice.tres")

@export var camera: Camera3D
@export var orders: HeroOrders
## An attack looks for an enemy where this body looks.
@export var hero: Hero
## Holds the attack that is kept pressed. Without it a press attacks at once.
@export var heavy: HeroHeavy

## On the floor, of the last walking order. Zero while nothing is pushed.
var _direction := Vector2.ZERO
var _sent: Vector2
## `orders.given` right after the last walking order.
var _given := 0
## The tick of the run when it was sent. It is only obeyed in the next one.
var _sent_tick := 0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		strike(&"key")
	elif event.is_action_released("attack") and heavy:
		heavy.release(&"key")
	elif event.is_action_pressed("drink") and not orders.is_over():
		orders.drink()


func _process(_delta: float) -> void:
	advance()


## Forgets the direction, so that one still held counts as new.
func release() -> void:
	_direction = Vector2.ZERO


func advance() -> void:
	var pushed := _pushed()
	if _direction == Vector2.ZERO and pushed.is_zero_approx():
		return
	# The rules ignore the orders of the dead, but the recording and the log would keep them.
	if orders.hero().health.is_dead():
		release()
	elif orders.is_dashing():
		return
	elif not pushed.is_zero_approx():
		_walk(on_floor(pushed))
	else:
		_stop()


## The direction on the floor that the keys or the stick point, or zero.
func heading() -> Vector2:
	var pushed := _pushed()
	return Vector2.ZERO if pushed.is_zero_approx() else on_floor(pushed)


## The same for the right stick.
func aim() -> Vector2:
	var pushed := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	return Vector2.ZERO if pushed.is_zero_approx() else on_floor(pushed)


## The attack button of `input` went down: without an enemy near it opens or takes, else it holds
## the charged attack or attacks.
func strike(input: StringName) -> void:
	if orders.world == null or orders.hero().health.is_dead():
		return
	if not _is_enemy_near() and (ReachActions.open(orders) or ReachActions.take(orders)):
		return
	if heavy and heavy.press(input, chosen):
		return
	var target := chosen()
	if target:
		orders.attack(target.id)


## The enemy an attack goes to now, or null: near where the right stick points, else by `pick`.
func chosen() -> SimActor:
	var targets := orders.targets().filter(_can_choose)
	var from := orders.hero().position
	var way := aim()
	if way != Vector2.ZERO:
		var simulation := orders.world.simulation
		var at := AimRules.point(
			simulation, orders.hero(), way, CHOICE.close, HeroOrders.AIM_RADIUS
		)
		if at != Vector2.INF:
			return pick(targets, at, Vector2.ZERO)
	return pick(targets, from, hero.looks())


## The closest target in the half of the floor that `facing` points to, else the closest one.
static func pick(targets: Array[SimActor], from: Vector2, facing: Vector2) -> SimActor:
	var closest: SimActor = null
	var closest_ahead: SimActor = null
	for each: SimActor in targets:
		var distance := from.distance_squared_to(each.position)
		if closest == null or distance < from.distance_squared_to(closest.position):
			closest = each
		if (each.position - from).dot(facing) <= 0.0:
			continue
		if closest_ahead == null or distance < from.distance_squared_to(closest_ahead.position):
			closest_ahead = each
	return closest_ahead if closest_ahead else closest


func _pushed() -> Vector2:
	# Typing in a text field is not walking.
	if get_viewport().gui_get_focus_owner() is TextEdit:
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


## The direction on the floor that looks like `pushed` on the screen.
func on_floor(pushed: Vector2) -> Vector2:
	var middle := camera.get_viewport().get_visible_rect().size / 2.0
	var from := FloorPoint.under(camera, middle)
	return from.direction_to(FloorPoint.under(camera, middle + pushed * PROBE))


func _walk(direction: Vector2) -> void:
	var walker := orders.hero()
	var from := walker.position
	var turned := _direction == Vector2.ZERO or absf(direction.angle_to(_direction)) > TURN
	# A wall can end the way before `_sent`, so what counts is where the order of the hero ends.
	var ends := walker.order == SimActor.Order.NONE or from.distance_to(walker.order_point) < REFILL
	var near := orders.given == _given and ends
	var point := _ahead(from, direction)
	# Against the edge of the floor the hero can stay put: the same order is not sent every frame.
	var moved := point.distance_to(_sent) > MIN_CHANGE
	if turned or (near and (moved or _can_walk_on(walker, direction))):
		_direction = direction
		_sent = point
		orders.move_to(point)
		_given = orders.given
		_sent_tick = orders.world.simulation.tick_count


## The point ahead, or how far a step can go towards it. Past a thin wall, the closest floor would
## be on its other side.
func _ahead(from: Vector2, direction: Vector2) -> Vector2:
	return Walking.slid(orders.world.simulation, from, from + direction * AHEAD)


## Whether a hero whose walk ended has room for a step: the body in the way has left.
func _can_walk_on(walker: SimActor, direction: Vector2) -> bool:
	var simulation := orders.world.simulation
	if walker.order != SimActor.Order.NONE:
		return false
	# Paused, or a frame without a tick: the last order still waits.
	if simulation.tick_count == _sent_tick:
		return false
	var length := walker.speed() / Simulation.TICKS_PER_SECOND
	var next := Walking.slid(simulation, walker.position, walker.position + direction * length)
	if next.is_equal_approx(walker.position):
		return false
	return BodyRules.in_the_way(simulation, walker, next) == null


func _stop() -> void:
	_direction = Vector2.ZERO
	# An attack or a click that came after goes on.
	if orders.given == _given:
		orders.move_to(orders.hero().position)


func _is_enemy_near() -> bool:
	var from := orders.hero().position
	return orders.targets().filter(_can_choose).any(
		func(each: SimActor) -> bool: return from.distance_to(each.position) <= NEAR
	)


## Whether the hero sees it, and it is on the screen or close.
func _can_choose(target: SimActor) -> bool:
	var from := orders.hero().position
	if not orders.world.simulation.sees(from, target.position):
		return false
	if from.distance_to(target.position) <= CHOICE.close:
		return true
	return FloorPoint.is_on_screen(camera, target.position, PointerMove.BODY_HEIGHT)
