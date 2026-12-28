class_name HeroDash
extends Node
## Turns the dash key, the gamepad button and the screen button into a dash of the hero: the way
## the keys or the stick point, else for a key toward the mouse, else the way the hero looks.

@export var camera: Camera3D
@export var orders: HeroOrders
@export var action: ActionMove
@export var hero: Hero

var _device := HintDevice.first()

@onready var _button: SkillButton = $Layer/Button


func _ready() -> void:
	_button.pressed.connect(dash)


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dash"):
		dash(event is InputEventKey)


func _process(_delta: float) -> void:
	var dasher := _usable_actor()
	_button.visible = dasher != null
	if dasher == null:
		return
	_button.key = ControlKeys.of(_device, "KEY_SPACE", "A")
	var tick := orders.world.simulation.tick_count
	var left := 0 if dasher.dash == null else maxi(dasher.dash.ready - tick, 0)
	_button.show_cooldown(left, dasher.stats.dash.cooldown_ticks)


## Asks for a dash. The rules ignore it during the cooldown.
func dash(to_pointer: bool = false) -> void:
	if _usable_actor() != null:
		orders.dash(_way(to_pointer))


## A dash toward `way` of the floor, such as that of a swipe.
func dash_toward(way: Vector2) -> void:
	if _usable_actor() != null:
		orders.dash(way)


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
