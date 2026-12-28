class_name HealBeam
extends Node3D
## Shows that a heal is coming and for whom: a lane on the floor from the healer to its friend,
## which a second lane fills up until the heal, and a plus sign. It only draws.

## Meters above the floor.
const AREA_HEIGHT := 0.05
const FILL_HEIGHT := 0.08

@onready var _area: Node3D = $Area
@onready var _fill: Node3D = $Fill
@onready var _healer: Enemy = get_parent()


func _ready() -> void:
	var area := _area as MeshInstance3D
	WarningEdge.along(area, WarningEdge.color_of(area))


func show_actor(actor: SimActor, tick: int) -> void:
	visible = actor.preparing != 0 and actor.attack.healing > 0
	if not visible:
		return
	var friend := _healer.world.simulation.actor(actor.preparing)
	var way := friend.position - actor.position
	var left := float(actor.strike_tick - tick) / actor.attack.prepare_ticks
	FloorLane.lay(_area, way, AREA_HEIGHT)
	FloorLane.lay(_fill, way * clampf(1.0 - left, 0.05, 1.0), FILL_HEIGHT)
