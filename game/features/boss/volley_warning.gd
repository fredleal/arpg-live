class_name VolleyWarning
extends Node3D
## Warns of arrows all around: a lane on the floor for each, as wide as what it hits and as long as
## it flies, which a second lane fills up until the shot. It only draws.

@export var area_material: Material
@export var fill_material: Material

var _areas: Array[MeshInstance3D] = []
var _fills: Array[MeshInstance3D] = []


func show_actor(actor: SimActor, tick: int) -> void:
	var attack := actor.attack
	visible = actor.preparing != 0 and attack.directions > 1
	if not visible:
		return
	var left := float(actor.strike_tick - tick) / attack.prepare_ticks
	var filled := clampf(1.0 - left, 0.05, 1.0) * attack.reach
	var ways := ArrowRules.ways(actor.aim, attack.directions)
	_grow(ways.size())
	for index in _areas.size():
		var shown := index < ways.size()
		var way := ways[index] if shown else Vector2.RIGHT
		_place(_areas[index], way, attack.reach, 0.05, shown)
		_place(_fills[index], way, filled, 0.08, shown)


## How many lanes are drawn now.
func lanes() -> int:
	return _areas.filter(func(lane: Node3D) -> bool: return lane.visible).size() if visible else 0


func _grow(count: int) -> void:
	while _areas.size() < count:
		_areas.append(_lane(area_material))
		_fills.append(_lane(fill_material))


func _lane(material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(ArrowRules.HIT_RADIUS * 2, 0.02, 1)
	mesh.material = material
	var lane := MeshInstance3D.new()
	lane.mesh = mesh
	add_child(lane)
	return lane


## From the boss outward, `length` meters along `way`.
func _place(lane: Node3D, way: Vector2, length: float, height: float, shown: bool) -> void:
	lane.visible = shown
	var forward := Vector3(way.x, 0, way.y)
	var basis_to := Basis.looking_at(forward)
	lane.basis = basis_to * Basis.from_scale(Vector3(1, 1, length))
	lane.position = forward * length / 2 + Vector3(0, height, 0)
