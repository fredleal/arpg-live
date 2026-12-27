class_name Modifier
extends RefCounted
## One change to one number of an actor: which one, how much, and whether it adds or multiplies.

enum Kind { ADD, MULTIPLY }

var stat: Item.Stat
## In the unit of the number: meters for speed and reach, percent for attack speed. A multiplier
## is a factor, so 1.5 is half as much again.
var amount: float
var kind: Kind


func _init(of_stat: Item.Stat, of_amount: float, of_kind := Kind.ADD) -> void:
	stat = of_stat
	amount = of_amount
	kind = of_kind
