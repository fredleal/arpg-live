class_name VolleyAbility
extends Ability
## A second attack, which makes its actor a boss (`BossRules`).

@export var attack: AttackStats
## The attack that the boss adds once it has changed at half of its health (`BossRules`), or null.
@export var turned: AttackStats
## Ticks of the change, in which it neither acts nor can be hurt. 0 is no change.
@export var turn_ticks: int


func decide(simulation: Simulation, hunter: SimActor, prey: SimActor) -> void:
	BossRules.decide(simulation, hunter, prey)


func scaled(damage_percent: int) -> Ability:
	var copy: VolleyAbility = duplicate()
	copy.attack = FloorRules.weapon(attack, damage_percent)
	if turned != null:
		copy.turned = FloorRules.weapon(turned, damage_percent)
	return copy


## A boss without a first attack does nothing.
func acts() -> bool:
	return false
