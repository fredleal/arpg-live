class_name ExitSignRules
extends Resource
## The numbers of the sign that leads to the exit.

## Seconds without new floor seen or an enemy gone after which the sign shows, though the hero has
## not seen the exit.
@export var patience: float
## Radians per second that the sign turns at most.
@export var turn_speed: float
## Meters: a door nearer than this is passed, and the sign points to the next one.
@export var door_passed: float
