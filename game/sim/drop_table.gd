class_name DropTable
extends Resource
## What a kind of actor can drop when it dies: items with weights, and a weight for nothing.

@export var nothing: int
@export var entries: Array[DropEntry]
## Without them every item comes out as it is, and nothing more is drawn from `rng`.
@export var rarity: RarityRules


func total_weight() -> int:
	var total := nothing
	for entry: DropEntry in entries:
		total += entry.weight
	return total


## One item, or null for nothing. A table without any weight draws nothing from `rng`.
func draw(rng: Rng) -> Item:
	if total_weight() <= 0:
		return null
	var weights := PackedInt32Array([nothing])
	for entry: DropEntry in entries:
		weights.append(entry.weight)
	var index := rng.pick_weighted(weights)
	if index == 0:
		return null
	var item := entries[index - 1].item
	# A potion is what it is: it draws nothing more.
	var plain := rarity == null or item.kind == Item.Kind.POTION
	return item if plain else rarity.roll(item, rng)
