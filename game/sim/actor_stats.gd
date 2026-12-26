class_name ActorStats
extends Resource
## The numbers of one kind of actor, so that a new actor is a `.tres` file.

## Meters per second.
@export var speed: float
@export var max_health: int
## Longest distance at which an actor that hunts notices its prey, in meters.
@export var detection: float
@export var attack: AttackStats
## A second attack, which makes it a boss (`BossRules`). Null for the others.
@export var volley: AttackStats
## How it heals its friends, which makes it a healer (`HealerRules`). It is prepared like an attack.
## Null for the others.
@export var heal: AttackStats
## A blow that hits every enemy around it on command (`BlowRules`). Null for those without it.
@export var blow: AttackStats
## A quick way out on command (`DashRules`). Null for the actors that cannot dash.
@export var dash: DashStats
## Below half of its health it walks this many times as fast, and waits this much less from one
## attack to the next. 0 changes nothing.
@export var haste: float
## Meters around the position that other bodies keep out of (`BodyRules`). 0 is no body. A reach
## shorter than two radii never gets to its target.
@export var body_radius: float
## A hunter steps back from a prey that is closer than this, in meters. 0 never does.
@export var keep_distance: float
## Actors with the same side are friends (`AttackRules`). 0 is no side.
@export var side: int
## Chooses the nearest enemy it notices as its prey (`TargetRules`), instead of keeping one.
@export var seeks: bool
## Picks items up by walking over them.
@export var picks_up: bool
## What it drops when it dies, or null for nothing.
@export var drops: DropTable


## No attack at all, or one with every number at 0, which is how data writes "no attack".
func has_attack() -> bool:
	if attack == null:
		return false
	return attack.damage != 0 or attack.reach != 0 or attack.cooldown_ticks != 0
