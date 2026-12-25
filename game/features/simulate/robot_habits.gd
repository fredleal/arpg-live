class_name RobotHabits
extends Resource
## How the careful robot plays, so that changing it needs no code. Distances are in meters.

## Ticks from when something is in view until the robot does something about it.
@export var reaction_ticks: int
## As far as it looks.
@export var sight: float
## How far it keeps from the edge of a warning and from the line of an arrow.
@export var margin: float
## The lengths of a step out of danger that it tries, shortest first.
@export var dodge_steps: PackedFloat32Array
## This many enemies within `group_radius` make it go back to a corridor.
@export var group_size: int
@export var group_radius: float
## A corridor farther than this is not worth going back to.
@export var retreat_meters: float
## The widest floor that it takes for a corridor, in tiles.
@export var corridor_width: int
## Ticks it waits in the corridor for the enemies to come into its reach.
@export var hold_ticks: int
## Ticks from one retreat until it may retreat again.
@export var retreat_every_ticks: int
