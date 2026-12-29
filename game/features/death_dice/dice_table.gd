class_name DiceTable
extends Resource
## The odds and amounts of the dice of death.

## The percent of each result of `DeathDice`. They add up to 100.
@export var odds: Dictionary[String, int]
## The part of the gold that a torn purse loses, in percent.
@export var purse_percent: int
@export var alms_min: int
@export var alms_max: int
## The first deaths of each class that cost nothing.
@export var free_deaths: int
