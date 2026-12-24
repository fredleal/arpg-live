class_name SimEvent
extends RefCounted
## Plain data about something that happened in one tick.

enum Kind { HIT, DEATH }

var kind: Kind
## Who hit, or who died.
var actor: int
## Who was hit. Only for a hit.
var target: int
## Only for a hit.
var damage: int


func _init(event_kind: Kind, who: int, whom: int = 0, amount: int = 0) -> void:
	kind = event_kind
	actor = who
	target = whom
	damage = amount
