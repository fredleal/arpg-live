class_name DungeonRules
extends Resource
## The numbers a dungeon is generated from, so that changing them needs no code. The map is a square
## grid of cells; a room takes part of a cell, and corridors join rooms of neighbouring cells.

## Tiles of 1 meter per side of the map.
@export var size: int
## Cells per side of the map.
@export var cells: int
@export var rooms_min: int
@export var rooms_max: int
## Tiles per side of a room.
@export var room_side_min: int
@export var room_side_max: int
## In tiles.
@export var corridor_width: int
## How often a room has each shape, against the others: 0 for never. The rooms of the start and of
## the exit are always plain.
@export var plain_weight: int
@export var pillars_weight: int
@export var cut_corners_weight: int
@export var inner_wall_weight: int
@export var l_shape_weight: int
## Per room, except the one the hero starts in.
@export var enemies_min: int
@export var enemies_max: int
## The first kind of enemy. None of any kind stands where it would notice the hero at the start.
@export var enemy: ActorStats
## The other kinds, which the rooms take in turn after `enemy`.
@export var more_enemies: Array[ActorStats] = []
## Takes the last place of each group of at least `healer_group`, or null for none in any room.
@export var healer: ActorStats
@export var healer_group: int
## Mixes a crowd, threats and rests over the rooms. Null for groups of `enemies_min` to
## `enemies_max` of one kind each.
@export var mix: RoomMix
## Alone in the room of the exit, which then fills its cell, and keeps the exit shut while it lives.
## Null for no boss.
@export var boss: ActorStats
## Takes the place of one threat of the floor (`EliteRooms`), or null for none. It needs a mix.
@export var elite: ActorStats
## Of 100 rooms off every shortest way to the exit, how many get a chest.
@export var chest_percent: int
@export var chest_drops: DropTable
## Close attacks that enemies prepare against the hero at once, or 0 for any number (`CloseTurns`).
@export var close_attackers: int


func cell_side() -> int:
	@warning_ignore("integer_division")
	return size / cells


## The kind of every enemy of a room. Room 0, where the hero starts, has none.
func kind_of(room: int) -> ActorStats:
	var kinds: Array[ActorStats] = [enemy]
	kinds.append_array(more_enemies)
	return kinds[(room - 1) % kinds.size()]


## The kind of the enemy at `place` of a group of `count` in a room: the healer, or the kind of the
## room. So a room has at most one healer, always with others.
func kind_at(room: int, place: int, count: int) -> ActorStats:
	var heals := healer != null and count >= healer_group and place == count - 1
	return healer if heals else kind_of(room)


## The kind of the enemy at `place` of a room of `dungeon`, which was made from these numbers.
func kind_in(dungeon: Dungeon, room: int, place: int) -> ActorStats:
	var count := dungeon.enemies[room].size()
	if mix == null:
		return kind_at(room, place, count)
	var threats: int = dungeon.threats.get(room, 0)
	var threat := place - (count - threats)
	if room == dungeon.elite_room and place == count - 1:
		return elite
	return mix.crowd if threat < 0 else _threat(room, threat, threats)


## The area that the room of the exit gets: the whole cell of `room` but its walls with a boss, or
## the room as it is without one.
func exit_area(room: Rect2i) -> Rect2i:
	if boss == null:
		return room
	var side := cell_side()
	return Rect2i(room.position / side * side + Vector2i.ONE, Vector2i.ONE * (side - 2))


## How far any enemy of a room may notice the hero.
func sight_in(room: int) -> float:
	if mix == null:
		return maxf(kind_of(room).detection, healer.detection if healer else 0.0)
	var farthest := 0.0
	for kind: ActorStats in _mixed_kinds():
		farthest = maxf(farthest, kind.detection)
	return farthest


## What is wrong with the numbers, or "" when a dungeon can be made of them.
func problem() -> String:
	if size > FloorWidth.MAX_SIDE:
		return "size must be at most %d" % FloorWidth.MAX_SIDE
	if rooms_min < 2 or rooms_min > rooms_max or rooms_max > cells * cells:
		return "rooms_min and rooms_max must be from 2 to the number of cells, in order"
	# A tile of wall around each room keeps two rooms apart.
	if room_side_min > room_side_max or room_side_max > cell_side() - 2:
		return "room_side_min and room_side_max must be in order, at most a cell without its walls"
	if corridor_width < 1 or corridor_width > room_side_min / 2:
		return "corridor_width must be from 1 to half of room_side_min"
	var other := _count_problem()
	if other.is_empty():
		other = _chest_problem()
	if other.is_empty():
		other = _shape_problem()
	return other if not other.is_empty() else _hiding_problem()


## In the order of `RoomShapes.Shape`.
func shape_weights() -> PackedInt32Array:
	return [plain_weight, pillars_weight, cut_corners_weight, inner_wall_weight, l_shape_weight]


func _count_problem() -> String:
	if elite != null and (mix == null or mix.threats_min < 1):
		return "an elite needs a mix with threats_min of at least 1"
	if mix != null:
		var lacks := mix.threats_max > 0 and more_enemies.is_empty()
		return "a mix with threats needs more_enemies" if lacks else mix.problem()
	if enemies_min < 1 or enemies_min > enemies_max or enemy == null:
		return "enemies_min and enemies_max must be at least 1 and in order, of a given enemy"
	return ""


## The threats of a room take the other kinds in turn. A healer only joins two or more, so that it
## is never alone, and two of the same room are never both healers.
func _threat(room: int, threat: int, threats: int) -> ActorStats:
	var kinds: Array[ActorStats] = more_enemies.duplicate()
	if healer != null and threats > 1:
		kinds.append(healer)
	return kinds[(room - 1 + threat) % kinds.size()]


## Every kind that a mixed room can hold.
func _mixed_kinds() -> Array[ActorStats]:
	var kinds: Array[ActorStats] = more_enemies.duplicate()
	kinds.append(mix.crowd)
	if healer != null:
		kinds.append(healer)
	if elite != null:
		kinds.append(elite)
	return kinds


func _chest_problem() -> String:
	if chest_percent < 0 or chest_percent > 100 or (chest_percent > 0 and chest_drops == null):
		return "chest_percent must be from 0 to 100, with chest_drops above 0"
	return ""


func _shape_problem() -> String:
	var shaped := 0
	for weight in shape_weights().slice(1):
		shaped += weight
	var least := Array(shape_weights()).min() as int
	if least < 0 or plain_weight + shaped == 0:
		return "each shape weight must be at least 0, and some weight above 0"
	# The walls of the shapes leave 2 tiles of floor, and need room for that.
	if shaped > 0 and (room_side_min < 7 or corridor_width > 2):
		return "shapes need room_side_min of at least 7 and corridor_width of at most 2"
	return ""


## Every room but the first needs a whole side of tiles that the start cannot be noticed from.
func _hiding_problem() -> String:
	if healer != null and healer_group < 2:
		return "healer_group must be at least 2, so that no healer is alone"
	# A mixed room is fuller, but still takes less than half of the smallest room.
	@warning_ignore("integer_division")
	var most := room_side_min * room_side_min / 2
	if mix == null and enemies_max >= room_side_min:
		return "enemies_max must be under room_side_min"
	if mix != null and mix.most() > most:
		return "a room of the mix must hold at most %d enemies" % most
	# The nearest the farthest side of a room can be: past half a room, 2 tiles of wall and a room.
	@warning_ignore("integer_division")
	var hidden := room_side_min + (room_side_min + 1) / 2 + 1
	var kinds := _mixed_kinds() if mix else more_enemies + ([enemy] as Array[ActorStats])
	if mix == null and healer != null:
		kinds.append(healer)
	if kinds.any(func(kind: ActorStats) -> bool: return kind.detection >= hidden):
		return "the detection of the enemy must be under %d with this room_side_min" % hidden
	return ""
