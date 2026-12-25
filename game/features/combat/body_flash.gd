class_name BodyFlash
extends RefCounted
## Turns a body white for a moment when it is hit. It lays one more material over every mesh it
## finds, so it does not matter how the body is built or which materials it has. It only draws.

const TICKS := 6
const WHITE: Material = preload("res://features/combat/body_flash.tres")

## What is white now, to take it off again also when the body lost a part meanwhile.
var _lit: Array[GeometryInstance3D] = []


## `hit_age` is the number of ticks since the hit, or -1 without one. Call it every frame.
func show_on(body: Node3D, hit_age: int) -> void:
	var flashing := hit_age >= 0 and hit_age < TICKS
	if flashing and _lit.is_empty():
		_lit.assign(body.find_children("*", "MeshInstance3D", true, false))
		_lay_over(WHITE)
	elif not flashing and not _lit.is_empty():
		_lay_over(null)
		_lit.clear()


func _lay_over(material: Material) -> void:
	for part in _lit:
		if is_instance_valid(part):
			part.material_overlay = material
