class_name BodyMoment
extends RefCounted
## What one body is doing at one tick. An age is the number of ticks since that happened, or -1
## when it did not. Directions are on the floor, as the body's parent sees them, and have length 1.

var walking := false
## Meters walked so far, which gives the place in the step.
var walked := 0.0
## How far a prepared attack is, from 0 to 1.
var wind_up := 0.0
var attack_age := -1
var hit_age := -1
var death_age := -1
## Where the attack goes.
var toward := Vector3.FORWARD
## Away from whoever hit last.
var away := Vector3.BACK
## Which way the body looks, as an angle around the vertical. At 0 the front is -Z.
var facing := 0.0
