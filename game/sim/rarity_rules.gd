class_name RarityRules
extends Resource
## How often a dropped item is common, magic or rare, and what its bonuses can be, as data.

## Of common, magic and rare: an item of each has 0, 1 and 2 bonuses.
@export var weights: PackedInt32Array
## The lowest and the highest amount of each kind of bonus that can come out.
@export var ranges: Dictionary[Item.Stat, Vector2i] = {}


## `base` itself when it comes out common or has bonuses of its own, otherwise a copy of it with
## bonuses of different kinds. The rarity is drawn either way.
func roll(base: Item, rng: Rng) -> Item:
	var count := rng.pick_weighted(weights)
	if count == 0 or not base.bonuses.is_empty():
		return base
	# In the order of the kinds, however the data lists them, so that a seed gives the same.
	var left := Item.Stat.values().filter(func(stat: int) -> bool: return ranges.has(stat))
	var drawn: Dictionary[Item.Stat, int] = {}
	while drawn.size() < count and not left.is_empty():
		var stat: Item.Stat = left.pop_at(rng.range_int(0, left.size() - 1))
		drawn[stat] = rng.range_int(ranges[stat].x, ranges[stat].y)
	var item: Item = base.duplicate()
	item.bonuses = drawn
	return item
