class_name HeroQuick
extends Node
## Turns the quick key, the right trigger and the screen button into the quick ability of the hero.
## The rules choose its direction, and `ArcView` draws it.

@export var orders: HeroOrders

@onready var _button: SkillButton = $Layer/Button


func _ready() -> void:
	_button.pressed.connect(use)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quick"):
		use()


func _process(_delta: float) -> void:
	var striker := _usable_actor()
	_button.visible = striker != null
	if striker == null:
		return
	var used := striker.stats.quick
	_button.title = "PUSH" if used.push > 0.0 else "THRUST"
	var left := maxi(striker.quick_ready - orders.world.simulation.tick_count, 0)
	_button.charged = LightRules.is_ready(orders.world.simulation, striker)
	_button.show_cooldown(left, striker.cooldown_of(used))


## Asks for the quick ability. The rules ignore it during the cooldown.
func use() -> void:
	if _usable_actor() != null:
		orders.quick()


## The hero, or null when it cannot strike: no run yet, a run that is over, or no quick ability.
func _usable_actor() -> SimActor:
	if orders.world == null or orders.hero() == null or orders.is_over():
		return null
	return orders.hero() if orders.hero().stats.quick != null else null
