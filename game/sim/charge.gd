class_name Charge
extends RefCounted
## One charge of an actor, from its aim to the end of the stun (`ChargerRules`).

## Only an aim can be left over: a preparation that is given up does not end it.
enum Phase { AIM, RUN, STUN }

var phase := Phase.AIM
## Where the lane ends: at the reach of the attack, or before it at a wall.
var end: Vector2
## Whether a wall cut the lane short.
var walled: bool
## Ids of the actors the run has hit.
var struck: Array[int] = []
## The tick the stun is over.
var stun_until: int
