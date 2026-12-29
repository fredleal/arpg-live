extends Node3D
## The hit of each class beside common enemies and their warnings, standing still: the hero is
## cold, thin strokes, and the danger warm, filled discs. `hit_colors_gray.tscn` shows it gray.

const HERO: PackedScene = preload("res://features/hero/hero.tscn")
const IDS: Array[String] = ["warrior", "archer", "mage"]
const ENEMIES: Array[ActorStats] = [
	preload("res://features/enemy/enemy.tres"),
	preload("res://features/archer/archer.tres"),
	preload("res://features/charger/charger.tres"),
]
const RUNT: ActorStats = preload("res://features/runt/runt.tres")
const REACH := 2.0
const DEGREES := 120
## Meters between the fights of two classes.
const APART := 6.0

@onready var _world: World = $World


func _ready() -> void:
	_world.start(Rect2(-40, -40, 80, 80))
	_world.paused = true
	for index in IDS.size():
		_add_fight(index, _place(index - 1))


## The middle of the fight of one class: down the screen, so that wide and upright hold all three.
func _place(row: int) -> Vector2:
	return Vector2.ONE * row * APART / sqrt(2)


func _add_fight(index: int, at: Vector2) -> void:
	# Toward the right of the screen.
	var way := Vector2(1, -1).normalized()
	var hero: Hero = HERO.instantiate()
	add_child(hero)
	hero.dress(HeroClasses.named(IDS[index]).look)
	hero.position = Vector3(at.x, 0, at.y)
	hero.basis = Basis.looking_at(Vector3(way.x, 0, way.y))
	_add_stroke(HeroColors.of(IDS[index]), hero.transform)
	var near := _add_enemy(ENEMIES[index], at + way * REACH, at)
	near.preparing = 0
	var warning := _add_enemy(RUNT, at - way * 2.5, at)
	warning.preparing = near.id
	warning.strike_tick = warning.attack.prepare_ticks / 2
	for actor: SimActor in [near, warning]:
		Enemy.add_to(self, _world, actor.id)


func _add_stroke(shade: Color, where: Transform3D) -> void:
	var color := Color(shade, ArcView.ALPHA)
	var stroke := FlatPart.of(ArcView.stroke(REACH, DEGREES), color, true)
	stroke.transform = where.translated(Vector3.UP * ArcView.HEIGHT)
	add_child(stroke)


func _add_enemy(stats: ActorStats, at: Vector2, toward: Vector2) -> SimActor:
	var simulation := _world.simulation
	var actor := simulation.actor(simulation.add_actor(stats, at))
	actor.aim = ArrowRules.toward(at, toward)
	return actor
