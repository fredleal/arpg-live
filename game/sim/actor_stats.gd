class_name ActorStats
extends Resource
## The numbers of one kind of actor, so that a new actor is a `.tres` file.

## Meters per second.
@export var speed: float
@export var max_health: int
## Longest distance at which an actor that hunts notices its prey, in meters.
@export var detection: float
@export var attack: AttackStats
