class_name IsoCamera
extends Camera3D
## Orthographic camera at the isometric angle. It looks at `target`, or at `center` without one.

## Down by atan(1/sqrt(2)) and turned 45 degrees: the three axes look equally long.
const ANGLE := Vector3(-35.264, 45.0, 0.0)
## Far enough that nothing in the room falls behind the near plane.
const DISTANCE := 30.0

@export var target: Node3D
@export var center := Vector3.ZERO


func _ready() -> void:
	rotation_degrees = ANGLE
	update_position()


func _process(_delta: float) -> void:
	update_position()


func update_position() -> void:
	var focus := target.global_position if is_instance_valid(target) else center
	global_position = focus + global_basis.z * DISTANCE
