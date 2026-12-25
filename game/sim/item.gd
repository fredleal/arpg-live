class_name Item
extends Resource
## One thing an actor can wear, so that a new item is a `.tres` file.

## A potion is never worn: it is carried and drunk (`Potions`).
enum Kind { WEAPON, ARMOR, CHARM, POTION }

@export var title: String
@export var kind: Kind
## What wearing it adds to the numbers of the actor. Negative numbers take away.
@export var damage: int
@export var max_health: int
## Meters per second.
@export var speed: float
## Only for a potion: the health that drinking it gives back.
@export var heals: int
## Only for a potion: the most that can be carried.
@export var carry: int
