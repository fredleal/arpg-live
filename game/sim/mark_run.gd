class_name MarkRun
extends RefCounted
## The marks and the drops of life of one run (`MarkRules`).

## Without it cuts leave no mark and nothing bursts, as in the published game.
var table: MarkBurst
## How many marks each marked actor has, by its id.
var on: Dictionary[int, int] = {}
## Where the drops of life lie, in the order they got there.
var drops: Array[Vector2] = []


func count(actor_id: int) -> int:
	return on.get(actor_id, 0)
