class_name EnrageLook
extends Node3D
## Shows that a boss is faster: its body turns to another colour and a mark floats over it. It only
## draws.

@export var bodies: Array[MeshInstance3D]
@export var enraged_material: Material


func show_actor(actor: SimActor, _tick: int) -> void:
	visible = actor.is_enraged()
	for body in bodies:
		body.material_override = enraged_material if visible else null
