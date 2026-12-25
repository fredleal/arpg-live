class_name AttackStats
extends Resource
## The numbers of one attack, so that attacks are data.

@export var damage: int
## Longest distance that still hits, in meters.
@export var reach: float
## Ticks from one attack until the next one is allowed.
@export var cooldown_ticks: int
## Ticks the attacker stands still before the hit lands. 0 hits at once.
@export var prepare_ticks: int
## Meters per second of the arrow it shoots, which flies as far as `reach`. 0 hits without one.
@export var arrow_speed: float
