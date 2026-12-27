extends Node3D
## The warrior, the archer and the mage side by side, standing and in an attack, stopped while it is
## under way. With `flat` every body is one color, to compare the shapes alone.

const HERO: PackedScene = preload("res://features/hero/hero.tscn")
const STATS: ActorStats = preload("res://features/hero/hero.tres")
## Left to right.
const LOOKS: Array[HeroLook] = [
	preload("res://features/hero/looks/warrior.tres"),
	preload("res://features/hero/looks/archer.tres"),
	preload("res://features/hero/looks/mage.tres"),
]
## Tick at which the scene stops, and the ticks of the attack until then.
const STOP_TICK := 20
const STRUCK_TICKS := 2
## Meters from one place to the next, across and down the screen.
const COLUMN := 2.6
const ROW := 3.6

## Draws every body in one color.
@export var flat := false

var _attacks: Array[SimCommand] = []
var _heroes: Array[Hero] = []

@onready var _world: World = $World


func _ready() -> void:
	_world.start(Rect2(-40, -40, 80, 80))
	for column in LOOKS.size():
		_add_column(LOOKS[column], (column - 1) * COLUMN)
	for tick in range(1, STOP_TICK + 1):
		if tick == STOP_TICK - STRUCK_TICKS:
			for attack in _attacks:
				_world.send(attack)
		_world.step()
	_world.paused = true
	for hero in _heroes:
		hero.refresh()
	if flat:
		_flatten()


func _add_column(look: HeroLook, across: float) -> void:
	_add(look, _place(across, -ROW / 2))
	var attacker := _add(look, _place(across, ROW / 2))
	# The one it hits is not drawn. It stands toward the camera and to the right.
	var foe := _place(across, ROW / 2) + Vector2(1, 0.1).normalized() * 1.3
	_attacks.append(SimCommand.attack(attacker, _world.simulation.add_actor(STATS, foe)))


func _add(look: HeroLook, at: Vector2) -> int:
	var id := _world.simulation.add_actor(STATS, at)
	var hero: Hero = HERO.instantiate()
	add_child(hero)
	hero.follow(_world, id)
	hero.dress(look)
	# Now: a new body learns whom it attacks only after it is first shown.
	hero.refresh()
	_heroes.append(hero)
	return id


## A place on the floor, from where it is on the screen: across to the right, and down.
func _place(across: float, down: float) -> Vector2:
	return (Vector2(1, -1) * across + Vector2.ONE * down) / sqrt(2)


func _flatten() -> void:
	var one := StandardMaterial3D.new()
	one.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	one.albedo_color = Color(0.05, 0.05, 0.05)
	for hero in _heroes:
		for part: MeshInstance3D in hero.find_children("*", "MeshInstance3D", true, false):
			part.material_override = one
