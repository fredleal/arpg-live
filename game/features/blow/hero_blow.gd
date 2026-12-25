class_name HeroBlow
extends Node
## Turns the blow key, the gamepad button and the screen button into a blow of the hero all around,
## and shows on the floor how far it goes while it is prepared.

@export var orders: HeroOrders

@onready var _button: SkillButton = $Layer/Button
@onready var _area: PrepareWarning = $Area


func _ready() -> void:
	_button.pressed.connect(blow)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("blow"):
		blow()


func _process(_delta: float) -> void:
	var striker := _usable_actor()
	_button.visible = striker != null
	_area.visible = striker != null and striker.blow_strike != 0
	if striker == null:
		return
	var tick := orders.world.simulation.tick_count
	var stats := striker.stats.blow
	_button.show_cooldown(maxi(striker.blow_ready - tick, 0), striker.cooldown_of(stats))
	if _area.visible:
		_area.position = Vector3(striker.position.x, 0, striker.position.y)
		var left := float(striker.blow_strike - tick) / maxi(stats.prepare_ticks, 1)
		_area.show_fill(striker.reach(stats), left)


## Asks for a blow. The rules ignore it during the cooldown.
func blow() -> void:
	if _usable_actor() != null:
		orders.blow()


## The hero, or null when it cannot strike: no run yet, a run that is over, or no blow at all.
func _usable_actor() -> SimActor:
	if orders.world == null or orders.hero() == null or orders.is_over():
		return null
	return orders.hero() if orders.hero().stats.blow != null else null
