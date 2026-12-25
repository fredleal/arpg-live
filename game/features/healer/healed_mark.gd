class_name HealedMark
extends Label3D
## How much health a heal gave: a number that rises from the healed one, fades and removes itself.

const SECONDS := 0.9
## Meters above the floor where it starts, and how far it rises.
const START_HEIGHT := 1.6
const RISE := 1.4


func show_heal(on_floor: Vector2, healing: int) -> void:
	text = "+%d" % healing
	position = Vector3(on_floor.x, START_HEIGHT, on_floor.y)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", START_HEIGHT + RISE, SECONDS)
	tween.tween_property(self, "modulate:a", 0.0, SECONDS).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "outline_modulate:a", 0.0, SECONDS).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
