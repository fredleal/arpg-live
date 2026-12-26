class_name VolleyAbility
extends Ability
## A second attack, which makes its actor a boss (`BossRules`).

@export var attack: AttackStats


func decide(simulation: Simulation, hunter: SimActor, prey: SimActor) -> void:
	BossRules.decide(simulation, hunter, prey)


## A boss without a first attack does nothing.
func acts() -> bool:
	return false
