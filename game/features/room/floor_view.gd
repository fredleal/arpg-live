class_name FloorView
extends Node3D
## Draws the floor and the walls of a `FloorMap`, each as one object, and cuts down the walls that
## would hide the hero or an enemy next to the hero. It only draws.

## Meters from the hero to an enemy that counts as next to it.
const NEXT_TO := 3.0
const FLOOR_THICKNESS := 0.2

var _world: World
var _hero_id: int
var _map: FloorMap
## The instance of each drawn wall.
var _walls: Dictionary[Vector2i, int] = {}
var _lowered: Array[Vector2i] = []

@onready var _floor_mesh: MultiMeshInstance3D = $Floor
@onready var _wall_mesh: MultiMeshInstance3D = $Walls


func follow(world: World, hero_id: int) -> void:
	_world = world
	_hero_id = hero_id
	refresh()


func _process(_delta: float) -> void:
	if _world:
		refresh()


## Draws the floor of the run of the world as it is now.
func refresh() -> void:
	var map := _world.simulation.floor_map
	# Opening a situation replaces the simulation, and with it the floor.
	if map != _map:
		draw(map)
	var hero := _world.simulation.actor(_hero_id)
	var bodies: Array[Vector2] = []
	for each: SimActor in _world.simulation.actors():
		var near := hero != null and hero.position.distance_to(each.position) <= NEXT_TO
		if near and not each.health.is_dead():
			bodies.append(each.position)
	cut(bodies)


## Null draws nothing.
func draw(map: FloorMap) -> void:
	_map = map
	_walls.clear()
	_lowered.clear()
	var tiles: Array[Vector2i] = []
	var walls: Array[Vector2i] = []
	if map:
		walls = WallCut.drawn_walls(map)
		for y in map.rows.size():
			for x in map.rows[y].length():
				if map.rows[y][x] == FloorMap.FLOOR:
					tiles.append(Vector2i(x, y))
	_floor_mesh.multimesh.instance_count = tiles.size()
	for index in tiles.size():
		_place(_floor_mesh, index, tiles[index], Vector2(-FLOOR_THICKNESS, 0))
	_wall_mesh.multimesh.instance_count = walls.size()
	for index in walls.size():
		_walls[walls[index]] = index
		_place(_wall_mesh, index, walls[index], Vector2(0, WallCut.HEIGHT))


## The floor that is drawn, or null.
func map() -> FloorMap:
	return _map


## Gives the floor and the walls these colors.
func paint(floor_color: Color, wall_color: Color) -> void:
	_paint_one(_floor_mesh, floor_color)
	_paint_one(_wall_mesh, wall_color)


## Cuts down the walls in front of these bodies, and raises the others again.
func cut(bodies: Array[Vector2]) -> void:
	var lowered: Array[Vector2i] = []
	if _map:
		for body: Vector2 in bodies:
			for tile: Vector2i in WallCut.covering(_map, body):
				if _walls.has(tile) and not tile in lowered:
					lowered.append(tile)
	for tile: Vector2i in _lowered:
		if not tile in lowered:
			_place(_wall_mesh, _walls[tile], tile, Vector2(0, WallCut.HEIGHT))
	for tile: Vector2i in lowered:
		_place(_wall_mesh, _walls[tile], tile, Vector2(0, WallCut.STUB))
	_lowered = lowered


## The floor point that a player means by a point of the screen: what is seen there.
func point_under(camera: Camera3D, on_screen: Vector2) -> Vector2:
	var ground := FloorPoint.under(camera, on_screen)
	return WallCut.pick(_map, _lowered, ground) if _map else ground


func floor_count() -> int:
	return _floor_mesh.multimesh.instance_count


func wall_count() -> int:
	return _wall_mesh.multimesh.instance_count


## Kept here, because a headless engine does not keep the transforms of a `MultiMesh`.
func wall_height(tile: Vector2i) -> float:
	return WallCut.STUB if tile in _lowered else WallCut.HEIGHT


## The material of the scene file is shared by every view, so each gets a copy of its own.
func _paint_one(mesh: MultiMeshInstance3D, color: Color) -> void:
	var material: StandardMaterial3D = mesh.multimesh.mesh.surface_get_material(0).duplicate()
	material.albedo_color = color
	mesh.material_override = material


## Puts a box of 1 meter on a tile, from the height `span.x` to `span.y`.
func _place(mesh: MultiMeshInstance3D, index: int, tile: Vector2i, span: Vector2) -> void:
	var center := Vector2(_map.origin + tile) + Vector2.ONE * 0.5
	var at := Vector3(center.x, (span.x + span.y) / 2, center.y)
	var size := Basis.from_scale(Vector3(1, span.y - span.x, 1))
	mesh.multimesh.set_instance_transform(index, Transform3D(size, at))
