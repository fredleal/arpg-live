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


## How far the weapon of `actor` is drawn back at `tick`: for a prepared attack, or for a charged
## one that is held, which a tap does not show yet.
static func wind_up_of(actor: SimActor, tick: int) -> float:
	if actor.preparing != 0:
		var left := actor.strike_tick - tick
		return clampf(1.0 - float(left) / actor.attack.prepare_ticks, 0.0, 1.0)
	var held := tick - actor.held_since
	if actor.held_since == 0 or held < HeavyRules.TAP_TICKS:
		return 0.0
	return clampf(float(held) / actor.stats.heavy.hold_ticks, 0.0, 1.0)
