class_name DungeonLookView
extends Node3D
## Gives the floor, the walls and the light of a dungeon the look of its seed, and draws its
## decorations, each kind as one object. It only draws.

@export var floor_view: FloorView
## A `daylight.tscn` or a `dungeon_light.tscn`.
@export var lighting: Node3D

## A look to wear instead of the one of the seed, for a test scene.
var fixed: DungeonLook
var look: DungeonLook

var _placed: Array[Decoration] = []
## The decorations of walls that are cut down.
var _down: Dictionary[Decoration, bool] = {}
## The instance of each decoration, among those of its kind.
var _instances: Dictionary[Decoration, int] = {}

## In the order of `Decoration.Kind`.
@onready var _meshes: Array[Node] = [$Columns, $Banners, $Rubble, $Bones]


func _process(_delta: float) -> void:
	refresh()


## `floor_view` already draws the floor of this simulation.
func show_look(simulation: Simulation) -> void:
	look = fixed if fixed else DungeonLooks.of(simulation.seed_value)
	_paint()
	var map := floor_view.map()
	_placed.clear()
	if map:
		_placed = DecorationPlan.of(map, look, simulation.seed_value)
	_down.clear()
	_instances.clear()
	for kind in _meshes.size():
		_fill(kind)


## Takes down what is on a wall that is cut down, and puts it back when the wall rises.
func refresh() -> void:
	for each: Decoration in _placed:
		if each.kind > Decoration.Kind.BANNER:
			continue
		var down := floor_view.wall_height(each.tile) < WallCut.HEIGHT
		if down != is_down(each):
			_down[each] = down
			_place(each)


func is_down(each: Decoration) -> bool:
	return _down.get(each, false)


func placed() -> Array[Decoration]:
	return _placed


func _paint() -> void:
	floor_view.paint(look.floor_color, look.wall_color)
	# A dark dungeon has no sun.
	var sun := lighting.get_node_or_null("Light") as DirectionalLight3D
	if sun:
		sun.light_color = look.sun_color
	var world: WorldEnvironment = lighting.get_node("Environment")
	# The scene file shares one environment between all its instances.
	var environment: Environment = world.environment.duplicate()
	environment.background_color = look.background
	environment.ambient_light_color = look.ambient_color
	world.environment = environment


func _fill(kind: int) -> void:
	var mesh: MultiMeshInstance3D = _meshes[kind]
	var material := StandardMaterial3D.new()
	material.albedo_color = look.color_of(kind)
	mesh.material_override = material
	var of_kind := _placed.filter(func(each: Decoration) -> bool: return each.kind == kind)
	mesh.multimesh.instance_count = of_kind.size()
	for index in of_kind.size():
		_instances[of_kind[index]] = index
		_place(of_kind[index])


func _place(each: Decoration) -> void:
	var at := each.transform
	if is_down(each):
		at.basis = Basis.from_scale(Vector3.ZERO)
	var mesh: MultiMeshInstance3D = _meshes[each.kind]
	mesh.multimesh.set_instance_transform(_instances[each], at)
