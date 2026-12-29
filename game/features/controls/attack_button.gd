class_name AttackButton
extends CanvasLayer
## The large button of the basic attack: held, it charges. It shows what the left button of the
## mouse or X of the gamepad do too.

@export var orders: HeroOrders
@export var action: ActionMove
@export var heavy: HeroHeavy
## For a flick that starts on the button. Without it there is none.
@export var dash: HeroDash

var _device := HintDevice.first()
var _pressed_at := 0

@onready var _button: SkillButton = $Button


func _ready() -> void:
	visible = false
	_button.sword = true
	_button.pressed.connect(_on_pressed)
	_button.let_go.connect(_on_let_go)


func _on_pressed() -> void:
	_pressed_at = Time.get_ticks_msec()
	action.strike(&"button")


## The thumb rests here, so a flick from here rolls.
func _on_let_go(drag: Vector2) -> void:
	heavy.release(&"button")
	if dash != null and TouchMoves.is_flick(drag, Time.get_ticks_msec() - _pressed_at):
		dash.dash_toward(action.on_floor(drag.normalized()))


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
