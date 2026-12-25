class_name SimEvent
extends RefCounted
## Plain data about something that happened in one tick.

enum Kind { HIT, DEATH, PREPARE, SWAP }

var kind: Kind
## Who hit, who died, who began to prepare an attack, or who traded places.
var actor: int
## Who was hit, or is about to be, or gave up its place. Not for a death.
var target: int
## Only for a hit.
var damage: int


func _init(event_kind: Kind, who: int, whom: int = 0, amount: int = 0) -> void:
	kind = event_kind
	actor = who
	target = whom
	damage = amount
