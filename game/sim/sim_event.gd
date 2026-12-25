class_name SimEvent
extends RefCounted
## Plain data about something that happened in one tick.

enum Kind { HIT, DEATH, PREPARE, SWAP, HEAL, FIND, BLOW }

var kind: Kind
## Who hit, who died, who began to prepare an attack or a heal, traded places, healed, found an
## item or struck all around.
var actor: int
## Who was hit or healed, or is about to be, or gave up its place, or the id of the item. Not for
## a death or a blow.
var target: int
## Only for a hit.
var damage: int
## Only for a heal: the health that the target got back.
var healing: int


func _init(event_kind: Kind, who: int, whom: int = 0, amount: int = 0) -> void:
	kind = event_kind
	actor = who
	target = whom
	if kind == Kind.HEAL:
		healing = amount
	else:
		damage = amount
