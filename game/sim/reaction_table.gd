class_name ReactionTable
extends Resource
## The reactions of the elements and how long a mark lasts, so that they are data.

## Ticks a hit with an element leaves its mark.
@export var mark_ticks: int
## The longest a boss is ever frozen, stunned or blinded by one reaction.
@export var boss_limit_ticks: int
## Ticks after a freeze, a stun or a blindness ends in which the next one does nothing, so that
## nobody is held for good. 0 is no break.
@export var hold_break_ticks: int
@export var reactions: Array[Reaction] = []


## The reaction of the two elements in either order, or null.
func find(one: ElementState.Element, other: ElementState.Element) -> Reaction:
	for each: Reaction in reactions:
		var same := each.first == one and each.second == other
		if same or (each.first == other and each.second == one):
			return each
	return null
