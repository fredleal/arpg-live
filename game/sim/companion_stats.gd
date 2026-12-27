class_name CompanionStats
extends ActorStats
## The numbers of one companion. Its `attack` hits enemies, or, with `healing`, heals the hero
## (`CompanionRules`).

## Whether the attack hits every enemy in reach, and not only the nearest.
@export var hits_all: bool
## The most that healing above full health adds to the shield of the hero.
@export var shield_limit: int
## Percent of each heal that goes to the shield also while the hero is hurt.
@export var shield_percent: int
## Meters around the hero that the burst of light gets to (`LightRules`). 0 means there is none,
## and a blow adds the shield to its damage instead.
@export var burst_reach: float
## Percent of the shield spent that the burst takes from each enemy, and gives to the hero.
@export var burst_damage_percent: int
@export var burst_heal_percent: int
## Meters from the hero within which it stands still.
@export var stay: float
## Farther than this from the hero it jumps back to it.
@export var leash: float
