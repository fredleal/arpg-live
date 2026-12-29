class_name TownTalk
extends CanvasLayer
## The button that talks to the villager nearby, what the villager says and what they sell. A tap
## on the button and the attack button of a gamepad talk, and then buy.

const BUTTON: PackedScene = preload("res://features/skill/skill_button.tscn")

var orders: HeroOrders
## The save that is paid from, or "" when nothing is sold.
var shop_path := ""

var _device := HintDevice.first()
var _button: SkillButton = BUTTON.instantiate()
var _said := Label.new()
var _offer := Label.new()
## The villager that is near, or -1.
var _near := -1


func _init() -> void:
	name = "Talk"
	visible = false
	_button.name = "Button"
	_button.title = "TALK"
	_button.pressed.connect(talk)
	add_child(_button)
	_add_line(_said, "Said", 30)
	_add_line(_offer, "Offer", 26)
	_offer.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_offer.add_theme_color_override("font_color", Color(1, 0.86, 0.5))


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		talk()


func _process(_delta: float) -> void:
	refresh()


## Says what the villager nearby has to say, if there is one, and what they sell. Said again, it
## buys.
func talk() -> void:
	if not visible or _near < 0:
		return
	if _offer.visible:
		Shop.buy(_near, shop_path)
	_said.text = "VILLAGER_%d" % (_near + 1)
	_said.show()
	_show_offer()


func _show_offer() -> void:
	_offer.visible = not shop_path.is_empty()
	if not _offer.visible:
		return
	var save := PlayerSave.load_file(shop_path)
	var asked := Shop.price(_near, save)
	_offer.text = Shop.offer(_near, save)
	_button.title = "BUY" if asked > 0 and save.purse.gold >= asked else "TALK"


func _hide_talk() -> void:
	_said.hide()
	_offer.hide()
	_button.title = "TALK"


func _add_line(line: Label, named: String, font_size: int) -> void:
	line.name = named
	line.visible = false
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_outline_color", Color.BLACK)
	line.add_theme_constant_override("outline_size", 10)
	add_child(line)


func refresh() -> void:
	if not visible or orders == null or orders.world == null or orders.hero() == null:
		return
	var near := TownSquare.villager_near(orders.hero().position)
	if near != _near:
		_hide_talk()
	_near = near
	_button.visible = near >= 0
	_button.key = ControlKeys.of(_device, "", "X")
	_place()


## Above the middle of the lower half, within the screen.
func _place() -> void:
	var screen := get_viewport().get_visible_rect().size
	# Narrow enough to stay between the worn items and the buttons of a wide screen.
	var wide := minf(560.0, screen.x - 32.0)
	var top := screen.y * (0.56 if screen.y > screen.x else 0.62)
	for line: Label in [_said, _offer]:
		line.size = Vector2(wide, 0)
		line.position = Vector2((screen.x - wide) / 2.0, top)
		top += line.get_combined_minimum_size().y + 8.0
