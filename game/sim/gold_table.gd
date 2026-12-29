class_name GoldTable
extends Resource
## The numbers of gold: what drops it, how much, and what the town sells for it. Data, so that
## balancing needs no code.

## Of 100 enemies that die, how many drop gold.
@export var enemy_percent: int
@export var enemy_min: int
@export var enemy_max: int
## The elite and the boss always drop, and a chest always spills.
@export var elite_min: int
@export var elite_max: int
@export var boss_min: int
@export var boss_max: int
@export var chest_min: int
@export var chest_max: int
## Meters from the middle of the hero to a pile that it takes.
@export var reach: float
## The price of each level of the weapon place, the first one first.
@export var forge_prices: Array[int] = []
## What each level adds to the damage of every blow.
@export var forge_damage: int
@export var potion_price: int
