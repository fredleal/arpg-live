class_name Item
extends Resource
## One thing an actor can wear, so that a new item is a `.tres` file.

enum Kind { WEAPON, ARMOR, CHARM }

@export var title: String
@export var kind: Kind
## What wearing it adds to the numbers of the actor. Negative numbers take away.
@export var damage: int
@export var max_health: int
## Meters per second.
@export var speed: float
