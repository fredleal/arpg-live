class_name ZoneRules
extends RefCounted
## What lies on the floor after a skill: burning ground, ice, a vortex, a falling meteor and a rain
## of arrows. Also the slow that ice leaves on an actor (ADR 0065). Walls hide from a zone as they
## do from a blow.


## A new zone that acts from the next tick on, for `ticks`.
static func add(
	simulation: Simulation, kind: Zone.Kind, owner: int, at: Vector2, ticks: int
) -> Zone:
	var zone := Zone.new()
	zone.kind = kind
	zone.owner = owner
	zone.at = at
	zone.from = simulation.tick_count
	zone.until = simulation.tick_count + ticks
	simulation.zones.append(zone)
	return zone


static func burn(simulation: Simulation, owner: int, at: Vector2, used: AttackStats) -> void:
	var zone := add(simulation, Zone.Kind.BURN, owner, at, used.burn_ticks)
	zone.attack = used
	zone.radius = used.burst_radius
	zone.every = maxi(used.burn_every_ticks, 1)


## One tick of every zone, in the order they were left.
static func act(simulation: Simulation) -> void:
	if simulation.zones.is_empty():
		return
	var still: Array[Zone] = []
	for zone: Zone in simulation.zones:
		if simulation.tick_count > zone.from:
			_act(simulation, zone)
		if simulation.tick_count < zone.until:
			still.append(zone)
	simulation.zones = still


## Slows by `percent`. A boss loses at most `boss_percent`. The stronger of two slows stays.
static func slow(
	simulation: Simulation, target: SimActor, percent: int, ticks: int, boss_percent: int
) -> void:
	var taken := mini(percent, boss_percent) if target.stats.volley != null else percent
	if simulation.tick_count < target.slowed_until:
		taken = maxi(taken, target.slow_percent)
	target.slow_percent = taken
	target.slowed_until = maxi(target.slowed_until, simulation.tick_count + ticks)


## The share of its speed that a slow leaves it.
static func pace(simulation: Simulation, walker: SimActor) -> float:
	if simulation.tick_count >= walker.slowed_until:
		return 1.0
	return 1.0 - walker.slow_percent / 100.0


static func _act(simulation: Simulation, zone: Zone) -> void:
	var owner := simulation.actor(zone.owner)
	if zone.kind == Zone.Kind.VORTEX:
		# The burst comes first: whoever it kills is not pulled in that tick.
		if zone.attack != null and simulation.tick_count == zone.until:
			_hit(simulation, owner, zone, SimEvent.Spell.IMPACT)
		_pull(simulation, zone)
	elif zone.kind == Zone.Kind.ICE:
		for each: SimActor in _inside(simulation, owner, zone):
			slow(simulation, each, zone.slow_percent, zone.slow_ticks, zone.boss_percent)
	elif zone.kind == Zone.Kind.METEOR:
		if simulation.tick_count == zone.until:
			_hit(simulation, owner, zone, SimEvent.Spell.IMPACT)
	elif (simulation.tick_count - zone.from) % zone.every == 0:
		if zone.kind == Zone.Kind.RAIN:
			_hurt(simulation, owner, zone)
		else:
			_hit(simulation, owner, zone, SimEvent.Spell.BURN)


static func _inside(simulation: Simulation, owner: SimActor, zone: Zone) -> Array[SimActor]:
	return BlowRules.enemies_near(simulation, owner, zone.at, zone.radius)


static func _hit(
	simulation: Simulation, owner: SimActor, zone: Zone, spell: SimEvent.Spell
) -> void:
	var event := SimEvent.spell(owner.id, spell, zone.at)
	event.radius = zone.radius
	simulation.events.append(event)
	_hurt(simulation, owner, zone)


static func _hurt(simulation: Simulation, owner: SimActor, zone: Zone) -> void:
	var burns := zone.kind == Zone.Kind.BURN
	for each: SimActor in _inside(simulation, owner, zone):
		if each.is_dashing(simulation.tick_count):
			continue
		if burns:
			StrikeRules.hurt(simulation, owner.id, each, zone.attack.burn_damage)
		else:
			StrikeRules.damage(simulation, owner, each, zone.attack)


## Walls stop it, and so does a body in the way. A charger that aims or runs is not held.
static func _pull(simulation: Simulation, zone: Zone) -> void:
	for id: int in zone.pulls:
		var each := simulation.actor(id)
		if each.health.is_dead() or ChargerRules.keeps_its_lane(each):
			continue
		var to := each.position.move_toward(zone.at, zone.pulls[id])
		var next := Walking.slid(simulation, each.position, to)
		if BodyRules.in_the_way(simulation, each, next) == null and each.is_in_room(next):
			each.position = next
			each.route.clear()
