class_name TownTalk
extends CanvasLayer
## The button that talks to the villager nearby, and what the villager says. A tap on the button
## and the attack button of a gamepad talk.

const BUTTON: PackedScene = preload("res://features/skill/skill_button.tscn")
const STORY: TownStory = preload("res://features/town/story.tres")
const VILLAGER_COLOR := Color.WHITE
const DEMON_COLOR := Color(0.93, 0.55, 0.5)
## Meters the hero walks from where a line was said before it closes.
const WALKED_ON := 1.5

var orders: HeroOrders

var _device := HintDevice.first()
var _button: SkillButton = BUTTON.instantiate()
var _said := Label.new()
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
	_said.name = "Said"
	_said.add_to_group(HintTaken.GROUP)
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_said.add_theme_font_size_override("font_size", 30)
	_said.add_theme_color_override("font_outline_color", Color.BLACK)
	_said.add_theme_constant_override("outline_size", 10)
	add_child(_said)
	begin(StoryMemory.FIRST)


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		talk()


func _process(_delta: float) -> void:
	refresh()


## A new visit to the square, at `moment` of `StoryMemory`.
func begin(moment: String) -> void:
	_moment = moment
	_turns.resize(TownSquare.VILLAGERS.size())
	_turns.fill(0)
	_near = -1
	_said.hide()


## The line of the demon, to a hero who has just come back to the square.
func hear_demon() -> void:
	_say(STORY.demon_line, DEMON_COLOR, TownSquare.START)


## Says the next line of the villager nearby, if there is one.
func talk() -> void:
	if not visible or _near < 0:
		return
	var lines := STORY.lines_for(_moment, _near)
	_say(lines[_turns[_near] % lines.size()], VILLAGER_COLOR, orders.hero().position)
	_turns[_near] += 1


func _say(key: String, color: Color, at: Vector2) -> void:
	_said.text = key
	_said.add_theme_color_override("font_color", color)
	_said_at = at
	_said.show()


func refresh() -> void:
	if not visible or orders == null or orders.world == null or orders.hero() == null:
		return
	var at := orders.hero().position
	var near := TownSquare.villager_near(at)
	if near != _near or at.distance_to(_said_at) > WALKED_ON:
		_said.hide()
	_near = near
	_button.visible = near >= 0
	_button.key = ControlKeys.of(_device, "", "X")
	_place()


## Above the middle of the lower half, within the screen.
func _place() -> void:
	var screen := get_viewport().get_visible_rect().size
	var wide := minf(560.0, screen.x - 32.0)
	_said.size = Vector2(wide, 0)
	_said.position = Vector2((screen.x - wide) / 2.0, screen.y * 0.66)
