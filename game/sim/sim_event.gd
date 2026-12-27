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
	SPELL,
}

## What a `SPELL` event is, in its `target`.
enum Spell { VORTEX, WAVE, BLINK, METEOR, IMPACT, BURN }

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
## Only for a heal: the health that the target got back.
var healing: int
## Of a burst or spell: where it was. Of a wave, quick or charged one: its direction, of length 1.
var at: Vector2
## Only for a burst: how far around it hurt, in meters.
var radius: float
## Only for a reaction: what it is.
var reaction: Reaction


## A skill or a zone of `who` acts at `where`.
static func spell(who: int, what: Spell, where: Vector2) -> SimEvent:
	var event := SimEvent.new(Kind.SPELL, who, what)
	event.at = where
	return event


func _init(event_kind: Kind, who: int, whom: int = 0, amount: int = 0) -> void:
	kind = event_kind
	actor = who
	target = whom
	if kind == Kind.HEAL:
		healing = amount
	else:
		damage = amount
