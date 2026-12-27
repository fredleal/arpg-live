class_name ElementIcons
## The shapes of marks and reactions, drawn once into one picture, so that all of them are drawn
## with few draw calls. Each is white with a dark edge: its shape tells it apart without color.

enum Icon {
	DROP,
	BOLT,
	FLAME,
	SNOWFLAKE,
	STAR,
	BLIND,
	EMBERS,
	ICE,
	RING,
	CLOUDS,
	SPIKES,
	BADGE,
	BAR,
}

## Pixels of one icon in the picture, and of its dark edge. Shapes on the floor are drawn large,
## so their edge is thinner.
const CELL := 64
const EDGE := 4
const FLOOR_EDGE := 1
const DARK := Color(0.07, 0.05, 0.08)
const BOLT_SHAPE: PackedVector2Array = [
	Vector2(0.1, -0.95),
	Vector2(-0.6, 0.15),
	Vector2(-0.05, 0.15),
	Vector2(-0.25, 0.95),
	Vector2(0.6, -0.2),
	Vector2(0.05, -0.2),
	Vector2(0.45, -0.95),
]
const FLAME_SHAPE: PackedVector2Array = [
	Vector2(0.1, -0.95),
	Vector2(0.35, -0.45),
	Vector2(0.4, -0.1),
	Vector2(0.65, -0.45),
	Vector2(0.72, 0.3),
	Vector2(0.45, 0.75),
	Vector2(0, 0.9),
	Vector2(-0.45, 0.75),
	Vector2(-0.72, 0.3),
	Vector2(-0.6, -0.25),
	Vector2(-0.35, 0.0),
	Vector2(-0.25, -0.5),
]
## The outermost a shape that lies on the floor goes, so that its edge fits in its picture.
const FLOOR_RIM := 0.9

static var _atlas: ImageTexture


## `size` is the width and height on the screen, around `at`.
static func draw(on: CanvasItem, icon: Icon, at: Vector2, size: float, color: Color) -> void:
	var area := Rect2(at - Vector2.ONE * size / 2, Vector2.ONE * size)
	on.draw_texture_rect_region(atlas(), area, region(icon), color)


## A straight line, such as from one actor to another.
static func line(on: CanvasItem, from: Vector2, to: Vector2, width: float, color: Color) -> void:
	on.draw_set_transform(from, (to - from).angle())
	var area := Rect2(0, -width / 2, from.distance_to(to), width)
	# Only the middle of the bar, so that it has no gap at its ends.
	on.draw_texture_rect_region(atlas(), area, region(Icon.BAR).grow(-CELL / 4.0), color)
	on.draw_set_transform(Vector2.ZERO)


## Laid on the floor: a circle of `reach` meters around `center`, as the camera sees it.
static func on_floor(
	on: CanvasItem, icon: Icon, center: Vector2, reach: float, color: Color
) -> void:
	var camera := on.get_viewport().get_camera_3d()
	var middle := Vector3(center.x, 0, center.y)
	var origin := camera.unproject_position(middle)
	var rim := reach / FLOOR_RIM
	var across := camera.unproject_position(middle + Vector3(rim, 0, 0)) - origin
	var down := camera.unproject_position(middle + Vector3(0, 0, rim)) - origin
	on.draw_set_transform_matrix(Transform2D(across, down, origin))
	on.draw_texture_rect_region(atlas(), Rect2(-1, -1, 2, 2), region(icon), color)
	on.draw_set_transform(Vector2.ZERO)


static func region(icon: Icon) -> Rect2:
	return Rect2(icon * CELL, 0, CELL, CELL)


static func atlas() -> ImageTexture:
	if _atlas == null:
		var image := Image.create_empty(Icon.size() * CELL, CELL, false, Image.FORMAT_RGBA8)
		for icon: Icon in Icon.values():
			_paint(image, icon)
		_atlas = ImageTexture.create_from_image(image)
	return _atlas


static func _paint(image: Image, icon: Icon) -> void:
	for y in CELL:
		for x in CELL:
			var at := (Vector2(x, y) + Vector2.ONE / 2) / CELL * 2 - Vector2.ONE
			if _inside(icon, at):
				image.set_pixel(icon * CELL + x, y, Color.WHITE)
			elif _near(icon, at):
				image.set_pixel(icon * CELL + x, y, DARK)


static func _near(icon: Icon, at: Vector2) -> bool:
	var lies := icon in [Icon.RING, Icon.CLOUDS, Icon.SPIKES]
	var reach := (FLOOR_EDGE if lies else EDGE) * 2.0 / CELL
	for turn in 8:
		if _inside(icon, at + Vector2.RIGHT.rotated(turn * TAU / 8) * reach):
			return true
	return false


## `at` is from -1 to 1 on both axes.
static func _inside(icon: Icon, at: Vector2) -> bool:
	match icon:
		Icon.DROP, Icon.BOLT, Icon.FLAME, Icon.EMBERS, Icon.BLIND:
			return _inside_sign(icon, at)
		Icon.BADGE:
			return at.length() < 0.9 and at.length() > 0.68
		Icon.BAR:
			return absf(at.x) < 0.85 and absf(at.y) < 0.85
	return _inside_round(icon, at)


static func _inside_sign(icon: Icon, at: Vector2) -> bool:
	match icon:
		Icon.DROP:
			var tip := at.y < 0.2 and at.y > -0.92 and absf(at.x) < (at.y + 0.92) * 0.5
			return tip or at.distance_to(Vector2(0, 0.3)) < 0.6
		Icon.BOLT:
			return Geometry2D.is_point_in_polygon(at, BOLT_SHAPE)
		Icon.FLAME:
			return Geometry2D.is_point_in_polygon(at, FLAME_SHAPE)
		Icon.EMBERS:
			# Three flames side by side: a burn, not the mark of fire.
			var step := Vector2(wrapf(at.x, -0.33, 0.33) * 4.5, (at.y - 0.2) * 1.4)
			return absf(at.x) < 0.95 and Geometry2D.is_point_in_polygon(step, FLAME_SHAPE)
	# A crossed out eye.
	var eye := absf(at.y) < 0.55 * (1.0 - at.x * at.x) and at.length() > 0.22
	return eye or (absf(at.x + at.y) < 0.14 and at.length() < 0.95)


static func _inside_round(icon: Icon, at: Vector2) -> bool:
	var far := at.length()
	var turn := at.angle()
	match icon:
		Icon.SNOWFLAKE:
			var arm := absf(wrapf(turn, -PI / 6, PI / 6)) * far
			return far < 0.92 and (arm < 0.11 or absf(far - 0.5) < 0.09)
		Icon.STAR:
			return far < 0.4 + 0.5 * pow(absf(cos((turn + PI / 2) * 2.5)), 6.0)
		Icon.ICE:
			var side := far * cos(wrapf(turn, -PI / 6, PI / 6))
			return side < 0.86 and side > 0.7
		Icon.RING:
			return far < FLOOR_RIM and far > FLOOR_RIM - 0.04
		Icon.CLOUDS:
			var puff := Vector2.RIGHT.rotated(snappedf(turn, TAU / 12)) * 0.79
			return at.distance_to(puff) < 0.11
	# Spikes: the edge of an explosion.
	var jag := 0.76 + 0.11 * (absf(wrapf(turn * 16 / TAU, -0.5, 0.5)) * 4 - 1)
	return far < jag + 0.02 and far > jag - 0.02
