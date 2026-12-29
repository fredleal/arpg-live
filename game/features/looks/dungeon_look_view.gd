class_name DungeonLookView
extends Node3D
## Gives the floor, the walls and the light of a dungeon the look of its floor, and draws its
## objects, each kind as one mesh drawn many times. It only draws.

@export var floor_view: FloorView
## A `daylight.tscn` or a `dungeon_light.tscn`.
@export var lighting: Node3D

## A look to wear instead of the one of the floor, for a test scene.
var fixed: DungeonLook
var look: DungeonLook

var _placed: Array[Decoration] = []
## The decorations of walls that are cut down.
var _down: Dictionary[Decoration, bool] = {}
## The instance of each decoration, among those of its kind.
var _instances: Dictionary[Decoration, int] = {}

## One for each object of the look that is worn.
var _meshes: Dictionary[LookObject, MultiMeshInstance3D] = {}


func _process(_delta: float) -> void:
	refresh()


## `floor_view` already draws the floor of this simulation, which is floor `floor_number` of its
## run.
func show_look(simulation: Simulation, floor_number: int) -> void:
	wear(fixed if fixed else DungeonLooks.of(floor_number))
	var map := floor_view.map()
	_placed.clear()
	if map:
		_placed = DecorationPlan.of(map, look, simulation.seed_value)
	_down.clear()
	_instances.clear()
	for old: MultiMeshInstance3D in _meshes.values():
		remove_child(old)
		old.queue_free()
	_meshes.clear()
	for object: LookObject in look.objects:
		_fill(object)


## Gives the floor, the walls and the light the colors of `worn`, and leaves the objects alone.
func wear(worn: DungeonLook) -> void:
	look = worn
	_paint()


## Takes down what is on a wall that is cut down, and puts it back when the wall rises.
func refresh() -> void:
	for each: Decoration in _placed:
		if not each.is_on_wall():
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
	# A dark dungeon has no sun, and only it has a light on the hero.
	var sun := lighting.get_node_or_null("Light") as DirectionalLight3D
	if sun:
		sun.light_color = look.sun_color
	var carried := lighting.get_node_or_null("HeroLight") as OmniLight3D
	if carried:
		carried.light_color = look.hero_light
	var world: WorldEnvironment = lighting.get_node("Environment")
	# The scene file shares one environment between all its instances.
	var environment: Environment = world.environment.duplicate()
	environment.background_color = look.background
	environment.ambient_light_color = look.ambient_color
	world.environment = environment


func _fill(object: LookObject) -> void:
	var mesh := MultiMeshInstance3D.new()
	mesh.multimesh = MultiMesh.new()
	mesh.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.multimesh.mesh = object.mesh
	add_child(mesh)
	_meshes[object] = mesh
	var of_kind := _placed.filter(func(each: Decoration) -> bool: return each.object == object)
	mesh.multimesh.instance_count = of_kind.size()
	for index in of_kind.size():
		_instances[of_kind[index]] = index
		_place(of_kind[index])


func _place(each: Decoration) -> void:
	var at := each.transform
	if is_down(each):
		at.basis = Basis.from_scale(Vector3.ZERO)
	_meshes[each.object].multimesh.set_instance_transform(_instances[each], at)
