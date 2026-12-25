class_name Chest
extends RefCounted
## One chest of a run, as plain data. It is not a body: actors walk over it.

## From 1, in the order the chests were added. An open order names the chest by it.
var id: int
## On the ground plane, in meters.
var position: Vector2
## The ids of the actors that keep it shut while one of them is alive.
var guards: PackedInt32Array
var drops: DropTable
var opened := false


func _init(chest_id: int, at: Vector2, guarded_by: PackedInt32Array, table: DropTable) -> void:
	id = chest_id
	position = at
	guards = guarded_by
	drops = table
