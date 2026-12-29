class_name TouchPlaces
extends LayoutPlaces
## Where the controls of a fight go on a touch screen: health and floor at the top left, the map and
## the pause at the top right, and the rest around the attack button, in reach of the right thumb.

## In screen units, of which a phone has 720 on its short side: 1.85 for each of its points.
const HEALTH := Vector2(351, 22)
const MAP := 140.0
const EDGE := 16.0
const GAP := 15.0
const PAUSE_SIDE := 88.0
const SMALL := 92.0
const ATTACK := 156.0
## The centres of the buttons, measured left and up from the bottom right corner.
const CLUSTER := {
	"Attack/Button": Vector2(94, 94),
	"Dash/Layer/Button": Vector2(236, 70),
	"Skills/Skill1": Vector2(236, 186),
	"Skills/Skill2": Vector2(94, 236),
	"Skills/Skill3": Vector2(350, 70),
	"Skills/Skill4": Vector2(70, 345),
	"PotionButton/Drink": Vector2(206, 300),
}


static func health() -> Rect2:
	return Rect2(Vector2(EDGE, EDGE), HEALTH)


func place(game: Node, screen: Vector2) -> void:
	for path: String in CLUSTER:
		var control: Control = game.get_node(path)
		if control is SkillButton:
			control.touch = true
		var side := ATTACK if path == "Attack/Button" else SMALL
		_put(control, _around(screen, CLUSTER[path], side))
	# The square has no attack, so talking takes its place.
	var talk: SkillButton = game.get_node("Town/Talk/Button")
	talk.touch = true
	_put(talk, _around(screen, CLUSTER["Attack/Button"], ATTACK))
	var buy: SkillButton = game.get_node("Town/Talk/Buy")
	buy.touch = true
	_put(buy, _around(screen, CLUSTER["Attack/Button"] + Vector2(0, ATTACK + GAP * 2), ATTACK))
	_place_top(game, screen)


static func _around(screen: Vector2, from_corner: Vector2, side: float) -> Rect2:
	return Rect2(screen - from_corner - Vector2.ONE * side / 2, Vector2.ONE * side)


func _place_top(game: Node, screen: Vector2) -> void:
	var map := screen.x - EDGE - MAP
	_put_map(game, Vector2(map, EDGE), MAP)
	var pause: Control = game.get_node("Menu/Pause")
	_put(pause, Rect2(map - GAP - PAUSE_SIDE, EDGE, PAUSE_SIDE, PAUSE_SIDE))
	var floor_name: Label = game.get_node("Hud/Floor")
	_put(floor_name, Rect2(EDGE, health().end.y + 8, HEALTH.x, 36))
	_put(game.get_node("GoldView/Hud/Held"), Rect2(EDGE, health().end.y + 48, HEALTH.x, 40))
	var boss: Label = game.get_node("Hud/EnemyHealth")
	_put(boss, Rect2(screen.x / 2 - 200, 165, 400, 56))
	boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Between the boss and the hero, clear of the thumbs.
	var line: Label = game.get_node("ScreenLayout/PickupLine/Line")
	_put(line, Rect2(EDGE, 224, screen.x - 2 * EDGE, 26))
