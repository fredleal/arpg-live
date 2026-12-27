class_name SkillStun
extends Resource
## How long a skill stuns, so that it is data. A boss gets less, and not again for a while
## (`StunRules`).

@export var ticks: int
@export var boss_ticks: int
## Ticks from one stun of a boss until the next one can take hold.
@export var boss_pause_ticks: int
