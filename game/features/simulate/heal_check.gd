class_name HealCheck
## The rules that no heal may break, for `FightCheck`.


## Whether this preparation is one of a heal: a healer prepares for a friend, not for its prey.
static func is_for_friend(simulation: Simulation, healer_id: int, target_id: int) -> bool:
	var healer := simulation.actor(healer_id)
	return healer.stats.heal != null and healer.prey != target_id


## Ticks that this preparation takes.
static func wait_of(simulation: Simulation, preparation: SimEvent) -> int:
	var stats := simulation.actor(preparation.actor).stats
	if is_for_friend(simulation, preparation.actor, preparation.target):
		return stats.heal.prepare_ticks
	return stats.attack.prepare_ticks


## `due` is the tick at which the healer ends its preparation, and `apart` the meters between the
## two when the healer acted. Returns the broken rule, or an empty text.
static func broken_by(simulation: Simulation, heal: SimEvent, due: int, apart: float) -> String:
	var healer := simulation.actor(heal.actor)
	var friend := simulation.actor(heal.target)
	if healer.stats.heal == null or healer == friend or healer.prey != friend.prey:
		return "a healer heals its friends"
	if heal.healing < 0 or heal.healing > healer.stats.heal.healing:
		return "a heal gives at most its healing"
	if healer.stats.heal.prepare_ticks > 0 and due != simulation.tick_count:
		return "heal after preparing"
	var reach := healer.stats.heal.reach + Simulation.ARRIVAL_TOLERANCE
	return "" if apart <= reach else "heal within reach"
