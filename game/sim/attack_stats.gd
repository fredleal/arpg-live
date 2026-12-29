class_name AttackStats
extends Resource
## The numbers of one attack, so that attacks are data.

@export var damage: int
## Health it gives to its target instead of hitting it. Only for the `heal` of a healer.
@export var healing: int
## Longest distance that still hits, in meters.
@export var reach: float
## Meters around the attacker that a prepared hit on its target misses, so that the warning is a
## ring with a safe middle. 0 is none.
@export var inner_reach: float
## Ticks from one attack until the next one is allowed.
@export var cooldown_ticks: int
## Ticks the attacker stands still before the hit lands. 0 hits at once.
@export var prepare_ticks: int
## Ticks a prepared attack leaves the attacker standing after its end, hit or miss.
@export var recover_ticks: int
## A prepared arrow flies along the aim taken when the preparation began, also with the target gone.
@export var locks_aim: bool
## Meters per second of the arrow it shoots, which flies as far as `reach`. 0 hits without one.
@export var arrow_speed: float
## Arrows shot at once, spread evenly all around, one of them at the target as it was when the
## preparation began. 0 or 1 is one arrow at the target.
@export var directions: int
## Meters per second at which the attacker runs along its aim, as far as `reach`, once prepared
## (`ChargerRules`). 0 is no charge.
@export var charge_speed: float
## Ticks a charge that a wall ends leaves the attacker stunned.
@export var stun_ticks: int
## Degrees of the arc in front of the attacker that it hits all of (`ArcRules`). 0 hits only the
## target.
@export var arc_degrees: int
## Weak enemies that its arrow goes through before the one that stops it. -1 goes through
## everybody.
@export var pierce: int
## An enemy with at most this much full health is weak for `pierce`.
@export var pierce_health: int
## Meters around the place where it bursts: every enemy there that no wall hides is hurt. An arrow
## bursts where it stops, and a strong attack is then a spell at an aim (`SpellRules`). 0 is none.
@export var burst_radius: float
## Meters across the line in front of the attacker that a quick or a charged one hits all of.
@export var line_width: float
## Meters a quick or a charged one pushes whoever it hits away.
@export var push: float
## A charged one pushes only those with at most this much full health (`HeavyRules`).
@export var push_health: int
## Ticks it is held up until letting go makes it (`HeavyRules`).
@export var hold_ticks: int
## Percent of its speed the actor walks at while this attack is under way (ADR 0058). For an attack,
## above 0 also lets it go on by itself while the actor walks. 0 means it stands for it.
@export var walk_percent: int
## Ticks after a hit of an attack during which the actor walks at `walk_percent`.
@export var walk_ticks: int
## Meters of the step toward its target that a hit of an attack takes.
@export var step: float
## Ticks the ground burns where a bolt burst, how much a bite takes, and from one to the next.
@export var burn_ticks: int
@export var burn_damage: int
@export var burn_every_ticks: int
## The mark a hit leaves, or that a finisher reacts with (`ElementRules`).
@export var element: ElementState.Element
