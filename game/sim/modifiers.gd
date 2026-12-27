class_name Modifiers
extends RefCounted
## All that changes the numbers of one actor, and the one place that adds it up. The order is:
## first all additions are summed, those of worn items and then the others, each in the order they
## came. Their sum is added to the number, and the result is then multiplied by each multiplier.
## A whole number is cut toward zero only after that, by who asks for it.

var _from_items: Array[Modifier] = []
var _added: Array[Modifier] = []
## Both lists in the order above, so that a number is one loop with nothing built on the way.
var _all: Array[Modifier] = []


func is_empty() -> bool:
	return _all.is_empty()


## What the worn items add, in place of what the ones worn before added.
func set_items(items: Array) -> void:
	_from_items.clear()
	for item: Item in items:
		for stat: Item.Stat in Item.Stat.values():
			var amount := item.total(stat)
			if amount != 0.0:
				_from_items.append(Modifier.new(stat, amount))
	_join()


func add(modifier: Modifier) -> void:
	_added.append(modifier)
	_join()


## Takes away that very one, which `add` was given.
func take(modifier: Modifier) -> void:
	_added.erase(modifier)
	_join()


## `base` with the modifiers of `stat`. An addition of `per` counts as 1, so 100 for a percent.
func apply(stat: Item.Stat, base: float, per := 1.0) -> float:
	var added := 0.0
	var factor := 1.0
	for each: Modifier in _all:
		if each.stat != stat:
			continue
		if each.kind == Modifier.Kind.ADD:
			added += each.amount
		else:
			factor *= each.amount
	return (base + added / per) * factor


func _join() -> void:
	_all = _from_items + _added
