class_name ChargeLane
extends Node3D
## Warns where a charger is about to run: a lane on the floor as wide as what it hits, which a
## second lane fills up until it starts, and an exclamation mark. It only draws.

## Meters above the floor.
const AREA_HEIGHT := 0.05
const FILL_HEIGHT := 0.08

@onready var _area: Node3D = $Area
@onready var _fill: Node3D = $Fill
@onready var _charger: Enemy = get_parent()


func show_actor(actor: SimActor, tick: int) -> void:
	visible = actor.preparing != 0 and actor.attack.charge_speed > 0.0
	if not visible:
		return
	var way := actor.charge.end - actor.position
	var target := _charger.world.simulation.actor(actor.preparing)
	var radii := actor.stats.body_radius + target.stats.body_radius
	var width := 2.0 * maxf(radii, ArrowRules.HIT_RADIUS)
	var left := float(actor.strike_tick - tick) / actor.attack.prepare_ticks
	FloorLane.lay(_area, way, AREA_HEIGHT)
	FloorLane.lay(_fill, way * clampf(1.0 - left, 0.05, 1.0), FILL_HEIGHT)
	_area.scale.x = width
	_fill.scale.x = width
