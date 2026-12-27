class_name Hero
extends Node3D
## Draws one actor: copies its position and faces where it walks. The front is -Z.

## The right arm with nothing but a stick, and with a sword: of a worn weapon or of the class.
@export var stick_arm: Mesh
@export var sword_arm: Mesh

var _world: World
var _actor_id: int
var _outfit: HeroOutfit


func _process(_delta: float) -> void:
	refresh()


func follow(world: World, actor_id: int) -> void:
	_world = world
	_actor_id = actor_id
	var hero_class := world.simulation.hero_class
	dress(null if hero_class.is_empty() else HeroClasses.named(hero_class).look)
	var start := _world.simulation.actor(_actor_id).position
	position = Vector3(start.x, 0, start.y)
	refresh()


## Draws it with `look`, or as `hero.tscn` without one.
func dress(look: HeroLook) -> void:
	if _outfit and _outfit.look == look:
		return
	if _outfit:
		_outfit.undress()
	_outfit = HeroOutfit.new(self, look)


## Whom it draws.
func actor_id() -> int:
	return _actor_id


## Which way the player sees it looking, on the floor.
func looks() -> Vector2:
	return _outfit.pose.looks() if _outfit else ($Pose as BodyPose).looks()


func refresh() -> void:
	if _world == null:
		return
	var actor := _world.simulation.actor(_actor_id)
	var on_floor := actor.position
	var next := Vector3(on_floor.x, 0, on_floor.y)
	if not next.is_equal_approx(position):
		basis = Basis.looking_at(next - position)
		position = next
	var pose := _outfit.pose
	pose.show_actor(_world, _actor_id)
	visible = pose.shows_body()
	_outfit.wear(actor)
