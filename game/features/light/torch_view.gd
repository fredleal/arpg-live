class_name TorchView
extends Node3D
## Draws the torches of a dungeon, all of them as two objects, and moves a few lights to those
## nearest to the hero. It only draws.

const RULES: TorchRules = preload("res://features/light/torches.tres")
const LIGHT: PackedScene = preload("res://features/light/place_light.tscn")
## Meters of a light above its flame: higher than the walls, so that it reaches far.
const LIGHT_ABOVE := 0.8
## The colors of a fire: of its flame and of its light.
const FLAME := Color(1, 0.62, 0.18)
const FIRE := Color(1, 0.6, 0.25)
## Meters of the middle of a handle below its flame.
const HANDLE_BELOW := 0.25

## The body whose nearest torches are lit.
var hero: Node3D

var _torches: Array[Vector3] = []
var _lights: Array[OmniLight3D] = []
var _energy := 0.0

@onready var _flames: MultiMeshInstance3D = $Flames
@onready var _handles: MultiMeshInstance3D = $Handles


func _ready() -> void:
	for index in RULES.lights_on - 1:
		var light: OmniLight3D = LIGHT.instantiate()
		_energy = light.light_energy
		light.visible = false
		add_child(light)
		_lights.append(light)


func _process(_delta: float) -> void:
	if hero:
		light_from(Vector2(hero.position.x, hero.position.z))


## Puts up the torches of a floor, or none without a `map`, as many and in the color of its `look`.
func show_floor(map: FloorMap, rooms: Array[Rect2i], seed_value: int, look: DungeonLook) -> void:
	var torches: Array[Vector3] = []
	if map:
		torches = TorchPlan.of(map, rooms, seed_value, look.torch_percent)
	burn(look.torch_color)
	show_torches(torches)


## Gives the flames and their light the color of `light`, or with `FIRE` those of a fire.
func burn(light: Color) -> void:
	var flame := FLAME if light == FIRE else light
	var material: StandardMaterial3D = _flames.multimesh.mesh.surface_get_material(0).duplicate()
	material.albedo_color = flame
	_flames.material_override = material
	for each: OmniLight3D in _lights:
		each.light_color = light


## `torches` are the places of their flames, as `TorchPlan` gives them.
func show_torches(torches: Array[Vector3]) -> void:
	_torches = torches
	_fill(_flames, 0.0)
	_fill(_handles, -HANDLE_BELOW)


func light_from(at: Vector2) -> void:
	var lit := TorchPlan.lit(_torches, at, _lights.size(), RULES.fade)
	var chosen := lit.keys()
	for index in _lights.size():
		var light := _lights[index]
		light.visible = index < chosen.size() and lit[chosen[index]] > 0.0
		if light.visible:
			light.position = _torches[chosen[index]] + Vector3.UP * LIGHT_ABOVE
			light.light_energy = _energy * lit[chosen[index]]


func lights() -> Array[OmniLight3D]:
	return _lights


func flame_count() -> int:
	return _flames.multimesh.instance_count


func _fill(mesh: MultiMeshInstance3D, above: float) -> void:
	mesh.multimesh.instance_count = _torches.size()
	for index in _torches.size():
		var at := _torches[index] + Vector3.UP * above
		mesh.multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
