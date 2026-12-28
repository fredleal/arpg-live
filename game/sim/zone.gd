class_name Zone
extends RefCounted
## Something a skill left on the floor, which acts for some ticks, as plain data (`ZoneRules`).

enum Kind { BURN, ICE, VORTEX, METEOR, RAIN }

var kind := Kind.BURN
## Actor id of who left it.
var owner: int
var at: Vector2
## Its damage and its radius (`burst_radius`), or null for ice and a vortex without a burst.
var attack: AttackStats
var radius: float
var from: int
## The last tick on which it acts.
var until: int
## Ticks from one bite of a burn, or one fall of a rain of arrows, to the next.
var every: int
## Percent of their speed that ice takes from those on it, and for how long after.
var slow_percent: int
var slow_ticks: int
## The most that ice takes from the speed of a boss.
var boss_percent: int
## For a vortex: meters each tick that it pulls each actor, by id.
var pulls: Dictionary[int, float] = {}
