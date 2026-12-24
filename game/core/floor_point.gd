class_name FloorPoint
extends RefCounted
## Where on the floor a point of the screen is.


## The point of the floor (y = 0) under a point of the screen, for a camera that looks down.
static func under(camera: Camera3D, on_screen: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(on_screen)
	var normal := camera.project_ray_normal(on_screen)
	var hit := origin - normal * (origin.y / normal.y)
	return Vector2(hit.x, hit.z)
