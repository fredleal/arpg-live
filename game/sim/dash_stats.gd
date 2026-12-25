class_name DashStats
extends Resource
## The numbers of a dash, so that a dash is data.

## Meters it covers, unless a wall is in the way.
@export var distance: float
## Ticks it lasts. Blows and arrows miss the whole time.
@export var ticks: int
## Ticks from the start of one dash until the next one is allowed.
@export var cooldown_ticks: int
