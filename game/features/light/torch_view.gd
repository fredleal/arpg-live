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
## Lights of the limit that another view has on, such as the one of the exit.
var taken := 0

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


## Puts up the torches of a floor, or none without a `map`, in the color of its `look`. `way` leads
## to the exit (`TorchPlan`).
func show_floor(
	map: FloorMap,
	rooms: Array[Rect2i],
	seed_value: int,
	look: DungeonLook,
	way := PackedVector2Array()
) -> void:
	var burning: Array[Vector3] = []
	var out: Array[Vector3] = []
	if map:
		var torches := TorchPlan.of(map, rooms, seed_value, way, look.torch_percent)
		for torch: Vector3 in torches:
			(burning if torches[torch] else out).append(torch)
	burn(look.torch_color)
	show_torches(burning, out)


## Gives the flames and their light the color of `light`, or with `FIRE` those of a fire.
func burn(light: Color) -> void:
	var flame := FLAME if light == FIRE else light
	var material: StandardMaterial3D = _flames.multimesh.mesh.surface_get_material(0).duplicate()
	material.albedo_color = flame
	_flames.material_override = material
	for each: OmniLight3D in _lights:
		each.light_color = light


## `torches` are the places of the flames that burn, as `TorchPlan` gives them, and `out` of those
## that do not: these have only a handle.
func show_torches(torches: Array[Vector3], out: Array[Vector3] = []) -> void:
	_torches = torches
	_fill(_flames, torches, 0.0)
	_fill(_handles, torches + out, -HANDLE_BELOW)


func light_from(at: Vector2) -> void:
	var lit := TorchPlan.lit(_torches, at, maxi(_lights.size() - taken, 0), RULES.fade)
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


func _fill(mesh: MultiMeshInstance3D, places: Array[Vector3], above: float) -> void:
	mesh.multimesh.instance_count = places.size()
	for index in places.size():
		var at := places[index] + Vector3.UP * above
		mesh.multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
