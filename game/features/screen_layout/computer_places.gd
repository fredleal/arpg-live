class_name ComputerPlaces
extends LayoutPlaces
## Where the controls of a fight go with mouse, keys and gamepad: one bar at the bottom, the pause
## and the small map at the top right. It remembers where they were, to put them back for touch.

const SLOT := 46.0
const SPACE := 6.0
const HEALTH := Vector2(244, 20)
const GAP := 14.0
## Under the slots, for the letters.
const BOTTOM := 24.0
const MAP := 112.0
const EDGE := 16.0
const PAUSE_FONT := 20
## The side of the round button that talks to a villager.
const TALK := 160.0
const SLOTS: PackedStringArray = [
	"Skills/Skill1", "Skills/Skill2", "Skills/Skill3", "Skills/Skill4", "Dash/Layer/Button"
]
## The normal size of the text of the pause button, to put it back. 0 while it has it.
var _pause_font := 0


static func bar_width() -> float:
	return HEALTH.x + GAP + SLOTS.size() * (SLOT + SPACE) - SPACE + GAP + SLOT


static func health(screen: Vector2) -> Rect2:
	var left := roundf((screen.x - bar_width()) / 2.0)
	var top := screen.y - BOTTOM - (SLOT + HEALTH.y) / 2.0
	return Rect2(Vector2(left, top), HEALTH)


func place(game: Node, screen: Vector2) -> void:
	var at := Vector2(health(screen).end.x + GAP, screen.y - BOTTOM - SLOT)
	for path: String in SLOTS:
		var button: SkillButton = game.get_node(path)
		button.square = true
		_put(button, Rect2(at, Vector2(SLOT, SLOT)))
		at.x += SLOT + SPACE
	at.x += GAP - SPACE
	_put(game.get_node("PotionButton/Drink"), Rect2(at, Vector2(SLOT, SLOT)))
	_place_top(game, screen)
	# Above the bar, which reaches under it on a narrow screen.
	var talk := Vector2(screen.x - EDGE - TALK, screen.y - BOTTOM - SLOT - EDGE - TALK)
	_put(game.get_node("Town/Talk/Button"), Rect2(talk, Vector2(TALK, TALK)))
	var buy := talk - Vector2(0, TALK + GAP * 2)
	_put(game.get_node("Town/Talk/Buy"), Rect2(buy, Vector2(TALK, TALK)))


func _restored(control: Control) -> void:
	if control.name == "Pause" and _pause_font > 0:
		TextSize.give_back(control, _pause_font)
		_pause_font = 0


func _place_top(game: Node, screen: Vector2) -> void:
	var right := screen.x - EDGE
	var pause: Button = game.get_node("Menu/Pause")
	_put(pause, Rect2(right - 44, EDGE, 44, 44))
	if _pause_font == 0:
		var shown := pause.get_theme_font_size("font_size")
		_pause_font = pause.get_meta(TextSize.META, shown)
	pause.add_theme_font_size_override("font_size", PAUSE_FONT)
	pause.size = Vector2(44, 44)
	_put_map(game, Vector2(right - MAP, 68), MAP)
	var floor_name: Label = game.get_node("Hud/Floor")
	_put(floor_name, Rect2(right - 220, 68 + MAP + 4, 220, 40))
	floor_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var gold: Label = game.get_node("GoldView/Hud/Held")
	_put(gold, Rect2(right - 220, 68 + MAP + 44, 220, 40))
	gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var boss: Label = game.get_node("Hud/EnemyHealth")
	_put(boss, Rect2(screen.x / 2 - 200, EDGE + 56, 400, 56))
	boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
