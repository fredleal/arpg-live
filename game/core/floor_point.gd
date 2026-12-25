class_name FloorPoint
extends RefCounted
## Where on the floor a point of the screen is.


## The point of the floor (y = 0) under a point of the screen, for a camera that looks down.
static func under(camera: Camera3D, on_screen: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(on_screen)
	var normal := camera.project_ray_normal(on_screen)
	var hit := origin - normal * (origin.y / normal.y)
	return Vector2(hit.x, hit.z)


## Whether the point `height` meters above this point of the floor is on the screen.
static func is_on_screen(camera: Camera3D, on_floor: Vector2, height: float) -> bool:
	var at := camera.unproject_position(Vector3(on_floor.x, height, on_floor.y))
	return camera.get_viewport().get_visible_rect().has_point(at)
