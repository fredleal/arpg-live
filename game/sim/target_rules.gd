class_name TargetRules
extends RefCounted
## Which prey an actor that seeks has: the nearest enemy that it notices, kept while that one lives
## and is noticed, so that it does not waver between two (ADR 0044).


## Without a noticed enemy the prey stays, so that `HuntRules` can search for it. A preparation or a
## charge keeps it too, and a blind, frozen or stunned actor chooses nobody.
static func choose(simulation: Simulation, seeker: SimActor) -> void:
	if not seeker.stats.seeks or seeker.preparing != 0 or ChargerRules.busy(seeker):
		return
	if ElementRules.is_blind(simulation, seeker) or ElementRules.is_held(simulation, seeker):
		return
	var kept := simulation.actor(seeker.prey)
	if kept != null and _notices(simulation, seeker, kept):
		return
	var found := _nearest(simulation, seeker)
	if found != null:
		seeker.prey = found.id


## The lowest id wins a tie: `NearBodies` gives the actors in that order.
static func _nearest(simulation: Simulation, seeker: SimActor) -> SimActor:
	var found: SimActor = null
	var best := INF
	for each: SimActor in simulation.near.around(seeker.position, seeker.stats.detection):
		var distance := seeker.position.distance_squared_to(each.position)
		# The distance first: the line of sight is the costly part.
		if distance < best and _notices(simulation, seeker, each):
			found = each
			best = distance
	return found


## Whether it is a living enemy within `detection`, in sight and in the room of the seeker.
static func _notices(simulation: Simulation, seeker: SimActor, other: SimActor) -> bool:
	if other == seeker or other.health.is_dead() or AttackRules.allies(seeker, other):
		return false
	var reach := seeker.stats.detection
	var near := AttackRules.is_in_reach(seeker.position, other.position, reach)
	if not near or not seeker.is_in_room(other.position):
		return false
	return simulation.sees(seeker.position, other.position)
