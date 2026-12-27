class_name Weapon
extends Resource
## One way for the hero to fight, so that a new weapon is a `.tres` file (ADR 0053).

## The key of its name in the texts of the game.
@export var title: String
## What an attack order does.
@export var attack: AttackStats
## What the blow command does.
@export var strong: AttackStats
## What the quick command does.
@export var quick: AttackStats
## What holding the attack makes, or null for nothing (`HeavyRules`).
@export var heavy: AttackStats
## Percent of its health that an actor has with this weapon: less makes it weaker up close.
@export var health_percent := 100


## Puts the attacks of this weapon into the numbers of an actor.
func arm(stats: ActorStats) -> void:
	stats.attack = attack
	stats.blow = strong
	stats.quick = quick
	stats.heavy = heavy
	stats.max_health = stats.max_health * health_percent / 100
