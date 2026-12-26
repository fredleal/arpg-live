class_name Reaction
extends Resource
## What two elements do together, as data.

enum Effect { FREEZE, JUMP, BLIND, STUN, EXPLODE, BURN }

## The two elements, in either order.
@export var first: ElementState.Element
@export var second: ElementState.Element
@export var effect: Effect
## How long it freezes, stuns, blinds or burns.
@export var ticks: int
## Meters around the target that steam, a jump or an explosion gets to.
@export var reach: float
## Of a jump, an explosion or one bite of a burn.
@export var damage: int
## Ticks from one bite of a burn to the next.
@export var every_ticks: int


## The name of its effect as data and text show it, such as "freeze".
func effect_name() -> String:
	var found: String = Effect.find_key(effect)
	return found.to_lower()
