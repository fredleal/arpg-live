class_name TownTalk
extends CanvasLayer
## The buttons that talk to the villager nearby and buy from them, what the villager says and what
## they sell. The attack button of a gamepad talks, and that of the first skill buys.

const BUTTON: PackedScene = preload("res://features/skill/skill_button.tscn")
const STORY: TownStory = preload("res://features/town/story.tres")
const VILLAGER_COLOR := Color.WHITE
const DEMON_COLOR := Color(0.93, 0.55, 0.5)
## Meters the hero walks from where a line was said before it closes.
const WALKED_ON := 1.5
## Screen units from the talk button up to the buy button.
const BUY_ABOVE := 176.0

var orders: HeroOrders
## The save that is paid from, or "" when nothing is sold.
var shop_path := ""

var _device := HintDevice.first()
var _button: SkillButton = BUTTON.instantiate()
var _buy: SkillButton = BUTTON.instantiate()
var _said := Label.new()
var _offer := Label.new()
## The villager that is near, or -1.
var _near := -1
var _moment := StoryMemory.FIRST
## How many lines each villager has said on this visit.
var _turns: Array[int] = []
var _said_at := Vector2.ZERO


func _init() -> void:
	name = "Talk"
	visible = false
	_button.name = "Button"
	_button.add_to_group(HintTaken.GROUP)
	_button.title = "TALK"
	_button.pressed.connect(talk)
	add_child(_button)
	_add_line(_said, "Said", 30)
	_add_line(_offer, "Offer", 26)
	_offer.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_offer.add_theme_color_override("font_color", Color(1, 0.86, 0.5))
	_buy.name = "Buy"
	_buy.add_to_group(HintTaken.GROUP)
	_buy.title = "BUY"
	_buy.visible = false
	_buy.pressed.connect(buy)
	add_child(_buy)
	_buy.offset_top -= BUY_ABOVE
	_buy.offset_bottom -= BUY_ABOVE
	begin(StoryMemory.FIRST)


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		talk()
	elif event.is_action_pressed("skill_1"):
		buy()


func _process(_delta: float) -> void:
	refresh()


## A new visit to the square, at `moment` of `StoryMemory`.
func begin(moment: String) -> void:
	_moment = moment
	_turns.resize(TownSquare.VILLAGERS.size())
	_turns.fill(0)
	_near = -1
	_hide_talk()


## The line of the demon, to a hero who has just come back to the square.
func hear_demon() -> void:
	_say(STORY.demon_line, DEMON_COLOR, TownSquare.START)


## Says the next line of the villager nearby, if there is one, and what they sell.
func talk() -> void:
	if not visible or _near < 0:
		return
	var lines := STORY.lines_for(_moment, _near)
	_say(lines[_turns[_near] % lines.size()], VILLAGER_COLOR, orders.hero().position)
	_turns[_near] += 1
	_show_offer()


## Pays for what the offer that is shown says.
func buy() -> void:
	if not visible or not _buy.visible:
		return
	Shop.buy(_near, shop_path)
	_show_offer()


func _say(key: String, color: Color, at: Vector2) -> void:
	_said.text = key
	_said.add_theme_color_override("font_color", color)
	_said_at = at
	_offer.hide()
	_buy.hide()
	_said.show()


func _show_offer() -> void:
	_offer.visible = not shop_path.is_empty()
	if not _offer.visible:
		return
	var save := PlayerSave.load_file(shop_path)
	var asked := Shop.price(_near, save)
	_offer.text = Shop.offer(_near, save)
	_buy.visible = asked > 0 and save.purse.gold >= asked


func _hide_talk() -> void:
	_said.hide()
	_offer.hide()
	_buy.hide()


func _add_line(line: Label, named: String, font_size: int) -> void:
	line.name = named
	line.add_to_group(HintTaken.GROUP)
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
	var at := orders.hero().position
	var near := TownSquare.villager_near(at)
	if near != _near or at.distance_to(_said_at) > WALKED_ON:
		_hide_talk()
	_near = near
	_button.visible = near >= 0
	_button.key = ControlKeys.of(_device, "", "X")
	_buy.key = ControlKeys.of(_device, "KEY_RIGHT_CLICK", "Y")
	_place()


## In the lower half, and higher when it is long: within a wide screen, and above the buttons of an
## upright one.
func _place() -> void:
	var screen := get_viewport().get_visible_rect().size
	# Narrow enough to stay between the worn items and the buttons of a wide screen.
	var wide := minf(560.0, screen.x - 32.0)
	var upright := screen.y > screen.x
	var height := 0.0
	for line: Label in [_said, _offer]:
		line.size = Vector2(wide, 0)
		height += line.get_combined_minimum_size().y + 8.0 if line.visible else 0.0
	var limit := screen.y * 0.73 if upright else screen.y
	var top := minf(screen.y * (0.56 if upright else 0.62), limit - height)
	for line: Label in [_said, _offer]:
		line.position = Vector2((screen.x - wide) / 2.0, top)
		top += line.get_combined_minimum_size().y + 8.0
