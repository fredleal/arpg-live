class_name HealCheck
## For `FightCheck`: the rules of a heal that a blow does not have.


## Whether a healer that prepared for `target_id` has stopped: it does when it loses its friend.
static func gave_up(simulation: Simulation, healer_id: int, target_id: int) -> bool:
	var healer := simulation.actor(healer_id)
	var for_friend := healer.stats.heal != null and healer.prey != target_id
	return for_friend and healer.preparing == 0


## The broken rule, or an empty text.
static func broken_by(simulation: Simulation, heal: SimEvent) -> String:
	var healer := simulation.actor(heal.actor)
	var friend := simulation.actor(heal.target)
	if healer.stats.heal == null or healer == friend or healer.prey != friend.prey:
		return "a healer heals its friends"
	if heal.healing < 1 or heal.healing > healer.stats.heal.healing:
		return "a heal gives at most its healing"
	return ""
