class_name GoldState
extends RefCounted
## The gold of one floor of a run, as plain data. `GoldRules` changes it. Without a table the run
## has no gold, as most test scenes.

var table: GoldTable
## What the draws of this floor start from.
var seed: int
## In the order they got to the floor.
var piles: Array[GoldPile] = []
## What the hero has taken in the run so far, also on the floors above.
var held: int
## The level of the weapon place that the hero started the run with.
var forge: int
## How much more the piles of this floor hold, in percent.
var more_percent: int
