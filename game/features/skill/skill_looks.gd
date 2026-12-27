class_name SkillLooks
extends Node3D
## Shows the chain of the warrior as links on the floor to where it was thrown, and its spin as two
## blades that turn around it. It goes by the clock of the world. It only draws.

## Ticks that the chain stays in view.
const CHAIN_TICKS := 18
## Ticks that the blades stay after a hit of the spin: longer than to the next one.
const SPIN_TICKS := 30
## Turns of the blades in a second.
const TURNS := 2.5
## Meters between two links, and above the floor.
const LINK_GAP := 0.3
const CHAIN_HEIGHT := 0.6
const BLADE_HEIGHT := 0.1
const BLADE_DEGREES := 70
const CHAIN_COLOR := Color(0.75, 0.78, 0.85)
const BLADE_COLOR := Color(1.0, 0.6, 0.15, 0.7)

var world: World

var _chain := Node3D.new()
var _blades := Node3D.new()
var _thrown := -CHAIN_TICKS
var _spun := -SPIN_TICKS
var _spinner := 0


func _ready() -> void:
	add_child(_chain)
	add_child(_blades)
	_blades.visible = false


func _process(_delta: float) -> void:
	if world:
		refresh()


func show_events(events: Array[SimEvent]) -> void:
	for event: SimEvent in events:
		if event.kind == SimEvent.Kind.CHAIN:
			_throw(world.simulation.actor(event.actor).position, event.at)
		elif event.kind == SimEvent.Kind.SPIN:
			_spin(event.actor)


func refresh() -> void:
	_chain.visible = world.clock() - _thrown < CHAIN_TICKS
	_blades.visible = world.clock() - _spun < SPIN_TICKS
	if not _blades.visible:
		return
	var at := world.simulation.actor(_spinner).position
	_blades.position = Vector3(at.x, BLADE_HEIGHT, at.y)
	_blades.rotation.y = -TAU * TURNS * world.clock() / Simulation.TICKS_PER_SECOND


## The chain or the blades that are in view.
func shown() -> int:
	return int(_chain.visible) + int(_blades.visible)


func clear() -> void:
	_thrown = -CHAIN_TICKS
	_spun = -SPIN_TICKS
	_chain.visible = false
	_blades.visible = false
	# What a run has drawn is not kept for the next one.
	NodePool.free_all(_chain.get_children())
	NodePool.free_all(_blades.get_children())


## Links turned by turns flat and upright, as those of a chain.
func _throw(from: Vector2, to: Vector2) -> void:
	NodePool.free_all(_chain.get_children())
	var way := ArrowRules.toward(from, to)
	for index in ceili(from.distance_to(to) / LINK_GAP):
		var link := TorusMesh.new()
		link.inner_radius = 0.07
		link.outer_radius = 0.16
		var node := _drawn(link, CHAIN_COLOR)
		var at := from + way * LINK_GAP * (index + 0.5)
		node.position = Vector3(at.x, CHAIN_HEIGHT, at.y)
		node.rotation = Vector3(PI / 2.0 * (index % 2), atan2(way.x, way.y), 0)
		_chain.add_child(node)
	_thrown = world.clock()


func _spin(actor_id: int) -> void:
	if _blades.get_child_count() == 0:
		var skill := world.simulation.actor(actor_id).stats.command("spin") as SpinSkill
		for half in 2:
			var blade := _drawn(ArcView.sector(skill.attack.reach, BLADE_DEGREES), BLADE_COLOR)
			blade.rotation.y = PI * half
			_blades.add_child(blade)
	_spinner = actor_id
	_spun = world.clock()


static func _drawn(mesh: Mesh, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	return node
