class_name PrepareWarning
extends Node3D
## Warns that an attack is coming: a disc as wide as the reach, which a second disc fills up
## until the hit, and an exclamation mark. It only draws.

## Off where the disc is not a danger, such as under the hero's own blow.
@export var edged := true

@onready var _area: Node3D = $Area
@onready var _fill: Node3D = $Fill


func _ready() -> void:
	if edged:
		var area := _area as MeshInstance3D
		WarningEdge.around(area, WarningEdge.color_of(area))


func show_actor(actor: SimActor, tick: int) -> void:
	var attack := actor.attack
	# Arrows all around and rings have their own warnings (`VolleyWarning`, `RingWarning`).
	var whole := attack.directions <= 1 and attack.inner_reach <= 0.0
	visible = actor.preparing != 0 and whole
	if not visible:
		return
	show_fill(attack.reach, float(actor.strike_tick - tick) / attack.prepare_ticks)


## The disc of `reach` meters, filled up to what of the preparation is not `left`, from 0 to 1.
func show_fill(reach: float, left: float) -> void:
	# Both meshes have a radius of 1 m.
	_area.scale = Vector3(reach, 1, reach)
	var filled := clampf(1.0 - left, 0.05, 1.0) * reach
	_fill.scale = Vector3(filled, 1, filled)
