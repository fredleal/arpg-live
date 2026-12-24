class_name HitFlash
extends MeshInstance3D
## A spark that shrinks away and removes itself.

const SECONDS := 0.2


func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.1, SECONDS)
	tween.tween_callback(queue_free)
