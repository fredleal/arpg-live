class_name DropTable
extends Resource
## What a kind of actor can drop when it dies: items with weights, and a weight for nothing.

@export var nothing: int
@export var entries: Array[DropEntry]


func total_weight() -> int:
	var total := nothing
	for entry: DropEntry in entries:
		total += entry.weight
	return total


## One item, or null for nothing. A table without any weight draws nothing from `rng`.
func draw(rng: Rng) -> Item:
	var total := total_weight()
	if total <= 0:
		return null
	var ticket := rng.range_int(1, total) - nothing
	if ticket <= 0:
		return null
	for entry: DropEntry in entries:
		ticket -= entry.weight
		if ticket <= 0:
			return entry.item
	return null
