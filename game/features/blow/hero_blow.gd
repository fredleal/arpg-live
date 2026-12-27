class_name HeroBlow
extends Node
## Turns the blow key, the gamepad button and the screen button into a blow of the hero, and shows
## on the floor how far a blow all around goes while it is prepared. A spell is aimed by the right
## stick, or for a key by the mouse, and otherwise goes to the best group. `MagicView` draws it.

## In screen units. Any length gives the same direction: the camera is orthographic.
const PROBE := 100.0

@export var orders: HeroOrders
## For the aim of a spell. Without it a spell has none.
@export var camera: Camera3D

@onready var _button: SkillButton = $Layer/Button
@onready var _area: PrepareWarning = $Area


func _ready() -> void:
	_button.pressed.connect(blow)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("blow"):
		blow(event is InputEventKey)


func _process(_delta: float) -> void:
	var striker := _usable_actor()
	_button.visible = striker != null
	_area.visible = striker != null and striker.blow_strike != 0
	if striker == null:
		return
	var tick := orders.world.simulation.tick_count
	var stats := striker.stats.blow
	var spell := SpellRules.is_spell(stats)
	_button.title = "SPELL" if spell else "BLOW"
	_area.visible = _area.visible and not spell
	_button.charged = LightRules.is_ready(orders.world.simulation, striker)
	_button.show_cooldown(maxi(striker.blow_ready - tick, 0), striker.cooldown_of(stats))
	if _area.visible:
		_area.position = Vector3(striker.position.x, 0, striker.position.y)
		var left := float(striker.blow_strike - tick) / maxi(stats.prepare_ticks, 1)
		_area.show_fill(striker.reach(stats), left)


## Asks for a blow. The rules ignore it during the cooldown.
func blow(to_pointer: bool = false) -> void:
	if _usable_actor() == null:
		return
	var at := _aim(to_pointer)
	if at == Vector2.INF:
		orders.blow()
	else:
		orders.cast(at)


## Where the player aims a spell, or `Vector2.INF` when they do not.
func _aim(to_pointer: bool) -> Vector2:
	var striker := orders.hero()
	if camera == null or not SpellRules.is_spell(striker.stats.blow):
		return Vector2.INF
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	var viewport := camera.get_viewport()
	if not stick.is_zero_approx():
		var middle := viewport.get_visible_rect().size / 2.0
		var from := FloorPoint.under(camera, middle)
		var way := from.direction_to(FloorPoint.under(camera, middle + stick * PROBE))
		return striker.position + way * striker.reach(striker.stats.blow) * stick.length()
	if to_pointer:
		return FloorPoint.under(camera, viewport.get_mouse_position())
	return Vector2.INF


## The hero, or null when it cannot strike: no run yet, a run that is over, or no blow at all.
func _usable_actor() -> SimActor:
	if orders.world == null or orders.hero() == null or orders.is_over():
		return null
	return orders.hero() if orders.hero().stats.blow != null else null
