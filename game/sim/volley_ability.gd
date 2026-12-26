class_name VolleyAbility
extends Ability
## A second attack, which makes its actor a boss (`BossRules`).

@export var attack: AttackStats


func decide(simulation: Simulation, hunter: SimActor, prey: SimActor) -> void:
	BossRules.decide(simulation, hunter, prey)


func scaled(damage_percent: int) -> Ability:
	var copy: VolleyAbility = duplicate()
	copy.attack = FloorRules.weapon(attack, damage_percent)
	return copy


## A boss without a first attack does nothing.
func acts() -> bool:
	return false
