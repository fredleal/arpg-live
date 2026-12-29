class_name RingWarning
extends Node3D
## Warns of an attack with a safe middle: a ring on the floor from `inner_reach` to `reach`, which a
## second ring fills from the outer edge inward until the hit, a bright edge on both sides and a
## mark. It only draws.

## Height of a ring, in meters: a torus pressed flat.
const FLAT := 0.02

@export var area_material: Material
@export var fill_material: Material

var _area: MeshInstance3D
var _fill: MeshInstance3D
var _outer_edge: MeshInstance3D
var _inner_edge: MeshInstance3D


func _ready() -> void:
	_area = _ring(area_material, 0.04)
	_fill = _ring(fill_material, 0.07)
	var color := (fill_material as StandardMaterial3D).albedo_color
	_outer_edge = _edge(color)
	_inner_edge = _edge(color)


func show_actor(actor: SimActor, tick: int) -> void:
	var attack := actor.attack
	visible = actor.preparing != 0 and attack.inner_reach > 0.0
	if not visible:
		return
	var left := float(actor.strike_tick - tick) / attack.prepare_ticks
	var filled := clampf(1.0 - left, 0.05, 1.0)
	_shape(_area, attack.inner_reach, attack.reach)
	_shape(_fill, lerpf(attack.reach, attack.inner_reach, filled), attack.reach)
	_shape(_outer_edge, attack.reach - WarningEdge.WIDTH, attack.reach)
	_shape(_inner_edge, attack.inner_reach, attack.inner_reach + WarningEdge.WIDTH)


## A solid, bright line that bounds the see-through ring, as `WarningEdge` gives the other warnings.
func _edge(color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.rings = 48
	mesh.ring_segments = 4
	var bright := Color(color.lightened(WarningEdge.TOWARD_WHITE), 1.0)
	var edge := FlatPart.of(mesh, bright)
	edge.name = "Edge"
	edge.position.y = 0.09
	add_child(edge, true)
	return edge


func _shape(ring: MeshInstance3D, inner: float, outer: float) -> void:
	var mesh: TorusMesh = ring.mesh
	mesh.outer_radius = outer
	mesh.inner_radius = inner
	ring.scale = Vector3(1, FLAT / maxf(outer - inner, FLAT), 1)


func _ring(material: Material, height: float) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.rings = 48
	mesh.ring_segments = 4
	mesh.material = material
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	ring.position.y = height
	add_child(ring)
	return ring
