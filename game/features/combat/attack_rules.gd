class_name AttackRules
extends RefCounted
## Pure rules that decide whether an attack may happen.


static func is_in_reach(from: Vector3, to: Vector3, reach: float) -> bool:
	return from.distance_to(to) <= reach


static func is_cooldown_over(last_attack_tick: int, current_tick: int, cooldown_ticks: int) -> bool:
	return current_tick - last_attack_tick >= cooldown_ticks
