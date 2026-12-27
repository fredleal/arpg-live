class_name Hero
extends Node3D
## Draws one actor: copies its position and faces where it walks. The front is -Z.

## The right arm with nothing but a stick, and with a sword: of a worn weapon or of the class.
@export var stick_arm: Mesh
@export var sword_arm: Mesh

var _world: World
var _actor_id: int
var _holds_blade := false


func _process(_delta: float) -> void:
	refresh()


func follow(world: World, actor_id: int) -> void:
	_world = world
	_actor_id = actor_id
	var hero_class := world.simulation.hero_class
	_holds_blade = not hero_class.is_empty() and HeroClasses.named(hero_class).holds_blade
	var start := _world.simulation.actor(_actor_id).position
	position = Vector3(start.x, 0, start.y)
	refresh()


## Which way the player sees it looking, on the floor.
func looks() -> Vector2:
	return ($Pose as BodyPose).looks()


func refresh() -> void:
	if _world == null:
		return
	var actor := _world.simulation.actor(_actor_id)
	var on_floor := actor.position
	var next := Vector3(on_floor.x, 0, on_floor.y)
	if not next.is_equal_approx(position):
		basis = Basis.looking_at(next - position)
		position = next
	# Not `@onready`: a hero is also drawn before it is in the tree.
	var pose: BodyPose = $Pose
	pose.show_actor(_world, _actor_id)
	visible = pose.shows_body()
	var arm: MeshInstance3D = $Pose/ArmRight
	arm.mesh = sword_arm if _holds_blade or actor.worn.has(Item.Kind.WEAPON) else stick_arm
