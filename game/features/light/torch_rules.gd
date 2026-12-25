class_name TorchRules
extends Resource
## The numbers of the torch light of a dungeon.

## The most lights that are on at once, with the one of the hero: the others go to the torches
## nearest to the hero. At most `DungeonLight.MAX_LIGHTS`.
@export var lights_on: int
## Meters over which the light of a torch fades, so that none jumps on or off.
@export var fade: float
