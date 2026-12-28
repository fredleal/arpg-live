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
	CHAIN,
	SPIN,
	YANK,
	GUARD,
	PARRY,
	QUAKE,
	SNARE,
	VOLLEY,
	LEAP,
	RAIN,
	RUN_EVENT,
}

## What a `SPELL` event is, in its `target`.
enum Spell { VORTEX, WAVE, BLINK, METEOR, IMPACT, BURN }

var kind: Kind
## Who hit or died, began to prepare an attack or a heal, traded places, healed, found an item, is
## stunned, struck all around, raised, held or let go a charged attack, has a full skill, set off
## a reaction, swung, shot what burst, threw a chain, spun, pulled or pushed
## someone, parries or shook the ground, or walked into the room of a run event.
var actor: int
## Who was hit, swung at or healed, or is about to be, or gave up its place, or the id of the item.
## Not for a death, a stun or a blow.
var target: int
## Only for a hit, and for a spin: which of its hits it is, from 1.
var damage: int
## Only for a hit of an attack: which one.
var used: AttackStats
## Only for a heal: the health that the target got back.
var healing: int
## Of a death, burst, spell, snare, rain or chain: where it was, or ended. Of a yank: where its
## target came to. Of a wave, volley, leap, quick or charged one: its direction, of length 1.
var at: Vector2
## Only for a burst or a meteor that fell: how far around it hurt, in meters.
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
