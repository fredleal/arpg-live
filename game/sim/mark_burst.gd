class_name MarkBurst
extends Resource
## The numbers of the marks that cuts leave and a spin bursts, as data (`MarkRules`).

## The most marks one enemy holds. An enemy with as many is full.
@export var max_marks := 3
## Damage of a burst for each mark.
@export var damage_per_mark: int
## A full enemy that bursts passes this damage to the enemies within this many meters of it.
@export var pass_radius: float
@export var pass_damage: int
## Health that the drop of a full burst gives back, and the meters from which the hero takes it.
@export var life_health: int
@export var life_reach: float
