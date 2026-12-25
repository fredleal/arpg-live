class_name FloorWidth
extends RefCounted
## Pure rule: where a floor is narrower than a corridor, although wide squares of floor cover it.
## Two such squares can touch along fewer tiles than their side, or share only a part that no square
## joins. The floor is a square of rows, as in `FloorMap`, of at most `MAX_SIDE` tiles per side.
##
## A row is a whole number here, one bit per tile from the lowest x, so it is quick to read.

const NONE := Vector2i(-1, -1)
const MAX_SIDE := 63


## The corner of a square of `width` tiles that would widen the first narrow place, or `NONE`.
static func narrow_spot(rows: PackedStringArray, width: int) -> Vector2i:
	var floors := _masks(rows)
	var squares := _squares(floors, width)
	var spot := _narrow_step(floors, squares, width)
	return spot if spot != NONE else _pinch(squares, width)


## The floor with squares opened until it has no narrow place. It ends: every turn opens a wall.
static func widened(rows: PackedStringArray, width: int) -> PackedStringArray:
	var result := rows.duplicate()
	var spot := narrow_spot(result, width)
	while spot != NONE:
		for y in range(spot.y, spot.y + width):
			result[y] = (
				result[y].substr(0, spot.x)
				+ FloorMap.FLOOR.repeat(width)
				+ (result[y].substr(spot.x + width))
			)
		spot = narrow_spot(result, width)
	return result


static func _masks(rows: PackedStringArray) -> PackedInt64Array:
	var masks := PackedInt64Array()
	for row in rows:
		var digits := row.reverse().replace(FloorMap.FLOOR, "1").replace(FloorMap.WALL, "0")
		masks.append(digits.bin_to_int())
	return masks


## Per row, the tiles where a square of floor has its lowest corner.
static func _squares(floors: PackedInt64Array, width: int) -> PackedInt64Array:
	var runs := PackedInt64Array()
	for row in floors:
		var run := row
		for right in range(1, width):
			run &= row >> right
		runs.append(run)
	var squares := PackedInt64Array()
	squares.resize(floors.size())
	for y in floors.size() - width + 1:
		var square := runs[y]
		for up in range(1, width):
			square &= runs[y + up]
		squares[y] = square
	return squares


## Two floor tiles side by side that no square holds both of.
static func _narrow_step(
	floors: PackedInt64Array, squares: PackedInt64Array, width: int
) -> Vector2i:
	for y in floors.size():
		var across := floors[y] & (floors[y] >> 1) & ~_covered(squares, y, width, width - 1)
		if across != 0:
			return _spot(across, y, floors.size() - width)
		if y + 1 == floors.size():
			break
		var down := floors[y] & floors[y + 1] & ~_covered(squares, y, width - 1, width)
		if down != 0:
			return _spot(down, y, floors.size() - width)
	return NONE


## The tiles of row `y` that the squares of the `rows_back` rows up to it mark, `reach` to the right
## of each corner.
static func _covered(squares: PackedInt64Array, y: int, rows_back: int, reach: int) -> int:
	var corners := 0
	for row in range(
		maxi(y - rows_back + 1, 0), mini(y - rows_back + 1 + rows_back, squares.size())
	):
		corners |= squares[row]
	var covered := 0
	for right in reach:
		covered |= corners << right
	return covered


## The corner of a square from the first tile of a row of bits, moved inside the floor.
static func _spot(bits: int, y: int, last: int) -> Vector2i:
	var x := 0
	while bits & (1 << x) == 0:
		x += 1
	return Vector2i(mini(x, last), mini(y, last))


## Two squares that share tiles, shifted on both axes, with no square at either turn between them.
static func _pinch(squares: PackedInt64Array, width: int) -> Vector2i:
	for y in squares.size():
		for dy in range(1 - width, width):
			if dy == 0 or y + dy < 0 or y + dy >= squares.size():
				continue
			var other := squares[y + dy]
			for dx in range(1, width):
				var bits := squares[y] & (other >> dx) & ~(squares[y] >> dx) & ~other
				if bits != 0:
					return _spot(bits, y, squares.size() - width) + Vector2i(dx, 0)
	return NONE
