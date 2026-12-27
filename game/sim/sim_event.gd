class_name SimEvent
extends RefCounted
## Plain data about something that happened in one tick.

enum Kind {
	HIT,
	DEATH,
	PREPARE,
	SWAP,
	HEAL,
	FIND,
	STUN,
	BLOW,
	REACTION,
	SWING,
	BURST,
	QUICK,
	HEAVY_RAISE,
	HEAVY_READY,
	HEAVY,
	FULL,
	SNARE,
	VOLLEY,
	LEAP,
	RAIN,
}

var kind: Kind
## Who hit or died, began to prepare an attack or a heal, traded places, healed, found an item, is
## stunned, struck all around, raised, held or let go a charged attack, has a full skill, set off
## a reaction, swung or shot what burst.
var actor: int
## Who was hit, swung at or healed, or is about to be, or gave up its place, or the id of the item.
## Not for a death, a stun or a blow.
var target: int
## Only for a hit.
var damage: int
## Only for a hit of an attack: which one.
var used: AttackStats
## Only for a heal: the health that the target got back.
var healing: int
## Where a burst, a snare or a rain was. For a volley or a leap: its direction.
## For a quick or a charged one: its direction, of length 1.
var at: Vector2
## Only for a reaction: what it is.
var reaction: Reaction


func _init(event_kind: Kind, who: int, whom: int = 0, amount: int = 0) -> void:
	kind = event_kind
	actor = who
	target = whom
	if kind == Kind.HEAL:
		healing = amount
	else:
		damage = amount
