class_name PrepareWarning
extends Node3D
## Warns that an attack is coming: a disc as wide as the reach, which a second disc fills up
## until the hit, and an exclamation mark. It only draws.

@onready var _area: Node3D = $Area
@onready var _fill: Node3D = $Fill


func show_actor(actor: SimActor, tick: int) -> void:
	var attack := actor.attack
	# Arrows all around have their own warning (`VolleyWarning`).
	visible = actor.preparing != 0 and attack.directions <= 1
	if not visible:
		return
	var left := float(actor.strike_tick - tick) / attack.prepare_ticks
	# Both meshes have a radius of 1 m.
	_area.scale = Vector3(attack.reach, 1, attack.reach)
	var filled := clampf(1.0 - left, 0.05, 1.0) * attack.reach
	_fill.scale = Vector3(filled, 1, filled)
