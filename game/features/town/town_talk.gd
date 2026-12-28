class_name TownTalk
extends CanvasLayer
## The button that talks to the villager nearby, and what the villager says. A tap on the button
## and the attack button of a gamepad talk.

const BUTTON: PackedScene = preload("res://features/skill/skill_button.tscn")

var orders: HeroOrders

var _device := HintDevice.first()
var _button: SkillButton = BUTTON.instantiate()
var _said := Label.new()
## The villager that is near, or -1.
var _near := -1


func _init() -> void:
	name = "Talk"
	visible = false
	_button.name = "Button"
	_button.title = "TALK"
	_button.pressed.connect(talk)
	add_child(_button)
	_said.name = "Said"
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_said.add_theme_font_size_override("font_size", 30)
	_said.add_theme_color_override("font_outline_color", Color.BLACK)
	_said.add_theme_constant_override("outline_size", 10)
	add_child(_said)


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		talk()


func _process(_delta: float) -> void:
	refresh()


## Says what the villager nearby has to say, if there is one.
func talk() -> void:
	if not visible or _near < 0:
		return
	_said.text = "VILLAGER_%d" % (_near + 1)
	_said.show()


func refresh() -> void:
	if not visible or orders == null or orders.world == null or orders.hero() == null:
		return
	var near := TownSquare.villager_near(orders.hero().position)
	if near != _near:
		_said.hide()
	_near = near
	_button.visible = near >= 0
	_button.key = ControlKeys.of(_device, "", "X")
	_place()


## Above the middle of the lower half, within the screen.
func _place() -> void:
	var screen := get_viewport().get_visible_rect().size
	var wide := minf(640.0, screen.x - 32.0)
	_said.size = Vector2(wide, 0)
	_said.position = Vector2((screen.x - wide) / 2.0, screen.y * 0.66)
