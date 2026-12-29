class_name Minimap
extends CanvasLayer
## A small map in a corner: the floor the hero has seen, the hero and, once seen, chests and exit.
## It is turned as the isometric camera turns the floor. A tap on it does nothing. It only draws.

const SEEN_COLOR := Color(0.6, 0.63, 0.72)
const CHEST_COLOR := Color(0.85, 0.5, 0.15)
const OPENED_COLOR := Color(0.4, 0.3, 0.2)

## In meters. `Vector2.INF` while there is none.
var exit := Vector2.INF
## Null until a run with walls is drawn.
var seen: SeenFloor
## How many times the image has changed.
var changes := 0

var _world: World
var _hero_id: int
var _image: Image
var _texture: ImageTexture
## The tile of the last look.
var _looked_from: Vector2i
## One per chest of the run, in the same order.
var _chests: Array[MapMark] = []

@onready var _floor: TextureRect = $Box/Tilted/Floor
@onready var _hero: MapMark = $Box/Tilted/Hero
@onready var _exit: MapMark = $Box/Tilted/Exit


func follow(world: World, hero_id: int) -> void:
	_world = world
	_hero_id = hero_id
	seen = null
	NodePool.free_all(_chests)
	_chests.clear()
	refresh()


func _process(_delta: float) -> void:
	refresh()


## Looks from where the hero is now, and draws what changed.
func refresh() -> void:
	if _world == null:
		return
	var map := _world.simulation.floor_map
	visible = map != null
	if map == null:
		return
	# Opening a situation replaces the simulation, and with it the floor. A door keeps the floor.
	if seen == null or seen.map.floor_of() != map.floor_of():
		_forget(map)
	seen.map = map
	var at := _world.simulation.actor(_hero_id).position
	# Once per tile: looking tests a line to every unseen tile around.
	if Vector2i(at.floor()) != _looked_from:
		_looked_from = Vector2i(at.floor())
		_draw_tiles(seen.look(at))
	_place(_hero, at)
	_show_chests(map)
	_exit.visible = exit.is_finite() and seen.has(map.floor_tile_at(exit))
	if _exit.visible:
		_place(_exit, exit)


## Also shows what was seen from `places`, where the hero has been in this run.
func remember(places: Array) -> void:
	refresh()
	if seen != null:
		for place: Vector2 in places:
			_draw_tiles(seen.look(place))


## Whether the exit has been seen.
func shows_exit() -> bool:
	return _exit.visible


## How many chests the map shows.
func chests_shown() -> int:
	return _chests.filter(func(marker: MapMark) -> bool: return marker.visible).size()


func _show_chests(map: FloorMap) -> void:
	var chests := _world.simulation.chests
	while _chests.size() < chests.size():
		var added: MapMark = _exit.duplicate()
		_exit.add_sibling(added)
		_hero.move_to_front()
		_chests.append(added)
	for index in _chests.size():
		var marker := _chests[index]
		marker.visible = (
			index < chests.size() and seen.has(map.floor_tile_at(chests[index].position))
		)
		if marker.visible:
			var opened := chests[index].opened
			marker.shape = MapMark.Shape.FRAME if opened else MapMark.Shape.SQUARE
			marker.color = OPENED_COLOR if opened else CHEST_COLOR
			_place(marker, chests[index].position)


func _forget(map: FloorMap) -> void:
	seen = SeenFloor.new(map)
	_looked_from = Vector2i.MAX
	_image = Image.create_empty(map.rows[0].length(), map.rows.size(), false, Image.FORMAT_RGBA8)
	_texture = ImageTexture.create_from_image(_image)
	_floor.texture = _texture


func _draw_tiles(tiles: Array[Vector2i]) -> void:
	if tiles.is_empty():
		return
	for tile: Vector2i in tiles:
		_image.set_pixelv(tile, SEEN_COLOR)
	_texture.update(_image)
	changes += 1


func _place(marker: Control, at: Vector2) -> void:
	var share := (at - Vector2(seen.map.origin)) / Vector2(_image.get_size())
	marker.position = share * _floor.size - marker.size / 2
