## Draws the icon of the installed game: the block of `icon.svg`, on a square that a phone can cut.
class_name AppIcon

## Android asks for 192 and 512 pixels, iOS for 180.
const SIZES: Array[int] = [180, 192, 512]
const BACKGROUND := Color("1f2a44")
## The sides of the block, on a square of 128.
const FACES: Array[Array] = [
	[Color("e0a458"), [Vector2(64, 24), Vector2(108, 50), Vector2(64, 76), Vector2(20, 50)]],
	[Color("b5793a"), [Vector2(20, 50), Vector2(64, 76), Vector2(64, 108), Vector2(20, 82)]],
	[Color("8a5a2b"), [Vector2(108, 50), Vector2(64, 76), Vector2(64, 108), Vector2(108, 82)]],
]
## Points of each pixel that are looked at, per side, to smooth the edges.
const SAMPLES := 4


static func path(size: int) -> String:
	return "res://features/phone_app/icons/icon_%d.png" % size


static func draw(size: int) -> Image:
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y: int in size:
		for x: int in size:
			image.set_pixel(x, y, _pixel(Vector2(x, y), 128.0 / size))
	return image


static func _pixel(corner: Vector2, unit: float) -> Color:
	var sum := Color(0, 0, 0, 0)
	for i: int in SAMPLES * SAMPLES:
		var offset := (Vector2(i % SAMPLES, i / SAMPLES) + Vector2(0.5, 0.5)) / SAMPLES
		sum += _color_at((corner + offset) * unit)
	return sum / (SAMPLES * SAMPLES)


static func _color_at(point: Vector2) -> Color:
	for face: Array in FACES:
		if Geometry2D.is_point_in_polygon(point, PackedVector2Array(face[1])):
			return face[0]
	return BACKGROUND
