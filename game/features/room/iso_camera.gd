class_name IsoCamera
extends Camera3D
## Orthographic camera at the isometric angle. It looks at `target`, or at `center` without one.
## It shows at least `min_view` meters, so the room fits wide, square and upright screens.

## Down by atan(1/sqrt(2)) and turned 45 degrees: the three axes look equally long.
const ANGLE := Vector3(-35.264, 45.0, 0.0)
## Far enough that nothing in the room falls behind the near plane.
const DISTANCE := 30.0

@export var target: Node3D
@export var center := Vector3.ZERO
## Smallest visible width and height in meters. The room with its walls is about 24.1 wide.
@export var min_view := Vector2(25, 16.5)

## Meters across and up the screen that the picture is moved by, such as while it shakes. Only what
## is drawn moves: this node stays, so a click lands where it would without it.
var picture_offset := Vector2.ZERO

var _picture_moved := false


func _ready() -> void:
	rotation_degrees = ANGLE
	update_position()
	update_size()
	# The last moment: the engine sends the place of this node to the renderer before it.
	RenderingServer.frame_pre_draw.connect(_move_picture)


func _process(_delta: float) -> void:
	update_position()
	update_size()


func update_position() -> void:
	var focus := target.global_position if is_instance_valid(target) else center
	global_position = focus + global_basis.z * DISTANCE


## `size` is the visible height (`KEEP_HEIGHT`). It grows on a screen too narrow for `min_view`.
func update_size() -> void:
	var screen := get_viewport().get_visible_rect().size
	size = maxf(min_view.y, min_view.x * screen.y / screen.x)


## Where the picture is taken from.
func picture_transform() -> Transform3D:
	return get_camera_transform().translated_local(Vector3(picture_offset.x, picture_offset.y, 0))


## Not `h_offset` and `v_offset`: `project_ray_origin` adds them, and with it every click.
func _move_picture() -> void:
	var moved := picture_offset != Vector2.ZERO
	if is_inside_tree() and (moved or _picture_moved):
		RenderingServer.camera_set_transform(get_camera_rid(), picture_transform())
		_picture_moved = moved
