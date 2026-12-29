class_name VolleyWarning
extends Node3D
## Warns of arrows all around, or of one along a locked aim: a lane on the floor for each, as wide
## as what it hits and as long as it flies or up to the wall that stops it, which a second lane
## fills up until the shot. It only draws.

## Halvings of the length of a lane: to the nearest few centimeters.
const STEPS := 8
const WIDTH := ArrowRules.HIT_RADIUS * 2

@export var area_material: Material
@export var fill_material: Material

## Whose walls end the lanes, or null for none. Set by who shows the actor.
var simulation: Simulation

var _areas: Array[MeshInstance3D] = []
var _fills: Array[MeshInstance3D] = []
var _edges: MultiMeshInstance3D


func _ready() -> void:
	# In the color of the filling, because the lane itself is dark. A test may draw without materials.
	if fill_material:
		_edges = WarningEdge.of_many((fill_material as StandardMaterial3D).albedo_color)
		add_child(_edges)


func show_actor(actor: SimActor, tick: int) -> void:
	var attack := actor.attack
	visible = actor.preparing != 0 and (attack.directions > 1 or attack.locks_aim)
	if not visible:
		return
	var left := float(actor.strike_tick - tick) / attack.prepare_ticks
	var filled := clampf(1.0 - left, 0.05, 1.0)
	var ways := ArrowRules.ways(actor.aim, attack.directions)
	_grow(ways.size())
	for index in _areas.size():
		var shown := index < ways.size()
		# The lanes of an earlier attack with more arrows lie nowhere.
		var way := ways[index] if shown else Vector2.ZERO
		var length := _length(actor.position, way, attack.reach) if shown else 0.0
		FloorLane.lay(_areas[index], way * length, 0.05)
		FloorLane.lay(_fills[index], way * length * filled, 0.08)
	if _edges:
		WarningEdge.lay(_edges, _areas, WIDTH)


## How many lanes are drawn now.
func lanes() -> int:
	return _areas.filter(func(lane: Node3D) -> bool: return lane.visible).size() if visible else 0


## How far an arrow gets from `from`: `reach`, or less when a wall or the bounds are in the way.
func _length(from: Vector2, way: Vector2, reach: float) -> float:
	if simulation == null or _is_open(from, from + way * reach):
		return reach
	var open := 0.0
	var walled := reach
	for step in STEPS:
		var half := (open + walled) / 2
		if _is_open(from, from + way * half):
			open = half
		else:
			walled = half
	return open


func _is_open(from: Vector2, to: Vector2) -> bool:
	var inside := to == to.clamp(simulation.bounds.position, simulation.bounds.end)
	return inside and simulation.sees(from, to)


func _grow(count: int) -> void:
	while _areas.size() < count:
		_areas.append(_lane(area_material))
		_fills.append(_lane(fill_material))


func _lane(material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(WIDTH, 0.02, 1)
	mesh.material = material
	var lane := MeshInstance3D.new()
	lane.mesh = mesh
	add_child(lane)
	return lane
