class_name ArcView
extends Node3D
## Shows the arc of each swing, and the cone or line of each quick ability, on the floor for a
## moment, as far and as wide as it hits, so that the player learns its reach. It goes by the
## clock of the world. It only draws.

## Ticks that a swing stays in view.
const SHOWN_TICKS := 12
## Straight pieces of the round edge.
const PIECES := 16
## Meters above the floor.
const HEIGHT := 0.05
const COLOR := Color(1.0, 0.95, 0.7, 0.55)

var world: World

## One node for each actor that has swung, under its id, or used its quick ability, under minus
## its id, and the tick of the last time.
var _drawn: Dictionary[int, MeshInstance3D] = {}
var _began: Dictionary[int, int] = {}


func _process(_delta: float) -> void:
	if world:
		refresh()


## `event` is a swing of the tick that just ended.
func show_swing(event: SimEvent) -> void:
	var run := world.simulation
	var attacker := run.actor(event.actor)
	# The companion is not an actor, and has no arc.
	if attacker == null:
		return
	var node := _node_of(event.actor)
	var used := attacker.attack
	node.mesh = sector(attacker.reach(used), used.arc_degrees)
	node.position = Vector3(attacker.position.x, HEIGHT, attacker.position.y)
	var way := ArrowRules.toward(attacker.position, run.actor(event.target).position)
	node.basis = Basis.looking_at(Vector3(way.x, 0, way.y))
	_began[event.actor] = world.clock()
	refresh()


## `event` is a quick ability of the tick that just ended: its `at` is the direction.
func show_quick(event: SimEvent) -> void:
	var attacker := world.simulation.actor(event.actor)
	var used := attacker.stats.quick
	var reach := attacker.reach(used)
	var node := _node_of(-event.actor)
	var ahead := 0.0
	if used.arc_degrees > 0:
		node.mesh = sector(reach, used.arc_degrees)
	else:
		var line := BoxMesh.new()
		line.size = Vector3(used.line_width, 0.02, reach)
		node.mesh = line
		ahead = reach / 2.0
	var at := attacker.position + event.at * ahead
	node.position = Vector3(at.x, HEIGHT, at.y)
	node.basis = Basis.looking_at(Vector3(event.at.x, 0, event.at.y))
	_began[-event.actor] = world.clock()
	refresh()


func refresh() -> void:
	for id: int in _drawn:
		var left := 1.0 - float(world.clock() - _began[id]) / SHOWN_TICKS
		_drawn[id].visible = left > 0.0
		_drawn[id].transparency = clampf(1.0 - left, 0.0, 1.0)


## How many arcs are in view.
func shown() -> int:
	return _drawn.values().filter(func(node: MeshInstance3D) -> bool: return node.visible).size()


func clear() -> void:
	NodePool.free_all(_drawn.values())
	_drawn.clear()
	_began.clear()


## A flat sector of a circle on the floor, around its -Z.
static func sector(radius: float, degrees: int) -> ArrayMesh:
	var corners := PackedVector3Array()
	var half := deg_to_rad(degrees / 2.0)
	for piece in PIECES:
		var from := lerpf(-half, half, float(piece) / PIECES)
		var to := lerpf(-half, half, float(piece + 1) / PIECES)
		corners.append(Vector3.ZERO)
		corners.append(Vector3(sin(from), 0, -cos(from)) * radius)
		corners.append(Vector3(sin(to), 0, -cos(to)) * radius)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _node_of(actor_id: int) -> MeshInstance3D:
	if not _drawn.has(actor_id):
		var material := StandardMaterial3D.new()
		material.albedo_color = COLOR
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		var node := MeshInstance3D.new()
		node.material_override = material
		add_child(node)
		_drawn[actor_id] = node
	return _drawn[actor_id]
