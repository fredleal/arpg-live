class_name AttackButton
extends CanvasLayer
## The large button of the basic attack: held, it charges. It shows what the left button of the
## mouse or X of the gamepad do too.

@export var orders: HeroOrders
@export var action: ActionMove
@export var heavy: HeroHeavy

var _device := HintDevice.first()

@onready var _button: SkillButton = $Button


func _ready() -> void:
	visible = false
	_button.pressed.connect(action.strike.bind(&"button"))
	_button.let_go.connect(func(_drag: Vector2) -> void: heavy.release(&"button"))


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _process(_delta: float) -> void:
	visible = orders.world != null and orders.hero() != null and not orders.is_over()
	if not visible:
		return
	var holder := orders.hero()
	_button.key = ControlKeys.of(_device, "KEY_CLICK", "X")
	var used := holder.stats.heavy
	var left := maxi(holder.heavy_ready - orders.world.simulation.tick_count, 0)
	_button.show_cooldown(left if used else 0, holder.cooldown_of(used) if used else 1)
