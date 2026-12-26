class_name HealAbility
extends Ability
## Heals its friends, which makes its actor a healer (`HealerRules`). It is prepared like an attack.

@export var heal: AttackStats


func decide(simulation: Simulation, hunter: SimActor, prey: SimActor) -> void:
	HealerRules.decide(simulation, hunter, prey)


func tends(simulation: Simulation, hunter: SimActor) -> bool:
	return HealerRules.tends(simulation, hunter)


func first_wait() -> int:
	return heal.cooldown_ticks
