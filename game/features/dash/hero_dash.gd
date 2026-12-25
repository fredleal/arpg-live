class_name HeroDash
extends Node
## Turns the dash key, the gamepad button and the screen button into a dash of the hero: the way
## the keys or the stick point, else for a key toward the mouse, else the way the hero looks.

@export var camera: Camera3D
@export var orders: HeroOrders
@export var action: ActionMove
@export var hero: Hero

@onready var _button: DashButton = $Layer/Button


func _ready() -> void:
	_button.pressed.connect(dash)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dash"):
		dash(event is InputEventKey)


func _process(_delta: float) -> void:
	_button.show_dash(_usable_actor(), orders.world.simulation.tick_count if orders.world else 0)


## Asks for a dash. The rules ignore it during the cooldown.
func dash(to_pointer: bool = false) -> void:
	if _usable_actor() != null:
		orders.dash(_way(to_pointer))


## The hero, or null when it cannot dash: no run yet, a run that is over, or no dash at all.
func _usable_actor() -> SimActor:
	if orders.world == null or orders.hero() == null or orders.is_over():
		return null
	return orders.hero() if orders.hero().stats.dash != null else null


func _way(to_pointer: bool) -> Vector2:
	var pushed := action.heading()
	if pushed != Vector2.ZERO:
		return pushed
	if to_pointer:
		var on_screen := camera.get_viewport().get_mouse_position()
		var way := FloorPoint.under(camera, on_screen) - orders.hero().position
		if not way.is_zero_approx():
			return way.normalized()
	return hero.looks()
