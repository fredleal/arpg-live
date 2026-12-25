class_name FloorLane
## Lays a lane, such as of an arrow or of a heal, from where its parent stands along the floor.


## The mesh of `lane` is 1 m long: it becomes as long as `way`, `height` meters above the floor.
## Without a way there is no direction to draw.
static func lay(lane: Node3D, way: Vector2, height: float) -> void:
	lane.visible = not way.is_zero_approx()
	if not lane.visible:
		return
	var forward := Vector3(way.x, 0, way.y)
	lane.basis = Basis.looking_at(forward) * Basis.from_scale(Vector3(1, 1, way.length()))
	lane.position = forward / 2 + Vector3(0, height, 0)
