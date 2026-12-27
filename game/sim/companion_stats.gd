class_name CompanionStats
extends ActorStats
## The numbers of one companion. Its `attack` hits enemies, or, with `healing`, heals the hero
## (`CompanionRules`).

## Whether the attack hits every enemy in reach, and not only the nearest.
@export var hits_all: bool
## The most that healing above full health adds to the shield of the hero.
@export var shield_limit: int
## Meters from the hero within which it stands still.
@export var stay: float
## Farther than this from the hero it jumps back to it.
@export var leash: float
