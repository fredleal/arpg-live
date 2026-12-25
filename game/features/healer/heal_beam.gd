class_name HealBeam
extends Node3D
## Shows that a heal is coming and for whom: a lane on the floor from the healer to its friend, which
## a second lane fills up until the heal, and a plus sign. It only draws.

## Meters above the floor.
const AREA_HEIGHT := 0.05
const FILL_HEIGHT := 0.08

@onready var _area: Node3D = $Area
@onready var _fill: Node3D = $Fill
@onready var _healer: Enemy = get_parent()


func show_actor(actor: SimActor, tick: int) -> void:
	visible = actor.preparing != 0 and actor.attack.healing > 0
	if not visible:
		return
	var friend := _healer.world.simulation.actor(actor.preparing)
	var way := friend.position - actor.position
	var left := float(actor.strike_tick - tick) / actor.attack.prepare_ticks
	_place(_area, way, AREA_HEIGHT)
	_place(_fill, way * clampf(1.0 - left, 0.05, 1.0), FILL_HEIGHT)


## From the healer outward, as long as `way`. The mesh is 1 m long.
func _place(lane: Node3D, way: Vector2, height: float) -> void:
	var forward := Vector3(way.x, 0, way.y)
	# On top of each other there is no direction to draw.
	lane.visible = not way.is_zero_approx()
	if lane.visible:
		lane.basis = Basis.looking_at(forward) * Basis.from_scale(Vector3(1, 1, way.length()))
	lane.position = forward / 2 + Vector3(0, height, 0)
