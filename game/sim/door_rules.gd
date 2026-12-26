class_name DoorRules
extends RefCounted
## How a room is shut and opened: the floor tiles around it become wall, and floor again. So walls
## do the rest: nobody walks, sees or shoots through a shut door.


## Whether no living body touches a tile that would become wall, so that nobody is stuck in one.
static func are_clear(simulation: Simulation, area: Rect2i) -> bool:
	for tile: Vector2i in around(simulation.floor_map, area):
		var corner := Vector2(simulation.floor_map.origin + tile)
		for each: SimActor in simulation.near.living:
			var nearest := each.position.clamp(corner, corner + Vector2.ONE)
			if each.position.distance_to(nearest) <= each.stats.body_radius:
				return false
	return true


## The floor tiles next to the room, corners too, as columns and rows from the origin of the map.
static func around(map: FloorMap, area: Rect2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var ring := area.grow(1)
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var tile := Vector2i(x, y) - map.origin
			if not area.has_point(Vector2i(x, y)) and map.is_floor_tile(tile.x, tile.y):
				tiles.append(tile)
	return tiles


## A new map takes the place of the old one, so that whoever draws or searches it sees the change.
## Every way that an actor was walking is searched again.
static func set_tiles(simulation: Simulation, tiles: Array[Vector2i], mark: String) -> void:
	var map := simulation.floor_map
	var rows := map.rows.duplicate()
	for tile: Vector2i in tiles:
		rows[tile.y] = rows[tile.y].substr(0, tile.x) + mark + rows[tile.y].substr(tile.x + 1)
	simulation.floor_map = FloorMap.new(map.origin, rows)
	for each: SimActor in simulation.near.living:
		each.route.clear()
