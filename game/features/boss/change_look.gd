class_name ChangeLook
extends Node3D
## Shows that a boss cannot be hurt while it changes: a shell of light around it. It only draws.


func show_actor(actor: SimActor, tick: int) -> void:
	visible = BossRules.is_changing(actor, tick)
