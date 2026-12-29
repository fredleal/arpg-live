class_name MarkRules
extends RefCounted
## Marks that the basic attack leaves and the spin bursts (issue #419): each cut of the hero leaves
## one, a burst does damage for each, a full one also passes damage to those close and leaves a drop
## of life.


## A hit of `used` by `attacker` has landed on `target`.
static func cut(
	simulation: Simulation, attacker: SimActor, target: SimActor, used: AttackStats
) -> void:
	var marks := simulation.marks
	var basic := attacker.id == Outcome.HERO and used == attacker.attack
	if marks.table == null or not basic or target.health.is_dead():
		return
	marks.on[target.id] = mini(marks.count(target.id) + 1, marks.table.max_marks)


## Uses up the marks of `targets`, and returns those of them that are still alive. All burst before
## any damage is passed on, and passed damage sets nothing off.
static func burst(
	simulation: Simulation, striker: SimActor, targets: Array[SimActor]
) -> Array[SimActor]:
	var table := simulation.marks.table
	if table == null:
		return targets
	var full: Array[SimActor] = []
	for target: SimActor in targets:
		var count := simulation.marks.count(target.id)
		if count == 0 or target.is_dashing(simulation.tick_count):
			continue
		simulation.marks.on.erase(target.id)
		StrikeRules.hurt(simulation, striker.id, target, table.damage_per_mark * count)
		if count == table.max_marks:
			full.append(target)
	for target: SimActor in full:
		_pass_on(simulation, striker, target)
	return targets.filter(func(each: SimActor) -> bool: return not each.health.is_dead())


## The hero takes the drops it is near to, while it is hurt.
static func pick_up(simulation: Simulation) -> void:
	var marks := simulation.marks
	if marks.drops.is_empty():
		return
	var hero := simulation.actor(Outcome.HERO)
	for at: Vector2 in marks.drops.duplicate():
		if hero.health.is_dead() or hero.health.current == hero.health.maximum:
			return
		if hero.position.distance_to(at) <= marks.table.life_reach:
			marks.drops.erase(at)
			_heal(simulation, hero, marks.table.life_health)


## For the state hash. Nothing in a run without marks, so that other runs keep their hash.
static func hashed(simulation: Simulation) -> String:
	var lines := ""
	var ids := simulation.marks.on.keys()
	ids.sort()
	for id: int in ids:
		if not simulation.actor(id).health.is_dead():
			lines += "cuts %d %d\n" % [id, simulation.marks.on[id]]
	for at: Vector2 in simulation.marks.drops:
		lines += "life %d %d\n" % [StateHash.millimeters(at.x), StateHash.millimeters(at.y)]
	return lines


static func _pass_on(simulation: Simulation, striker: SimActor, from: SimActor) -> void:
	var table := simulation.marks.table
	var event := SimEvent.new(SimEvent.Kind.BURST, striker.id)
	event.at = from.position
	event.radius = table.pass_radius
	simulation.events.append(event)
	simulation.marks.drops.append(from.position)
	var near := BlowRules.enemies_near(simulation, striker, from.position, table.pass_radius)
	for each: SimActor in near:
		if each != from and not each.is_dashing(simulation.tick_count):
			StrikeRules.hurt(simulation, striker.id, each, table.pass_damage)


static func _heal(simulation: Simulation, hero: SimActor, amount: int) -> void:
	var given := hero.health.heal(amount)
	simulation.events.append(SimEvent.new(SimEvent.Kind.HEAL, hero.id, hero.id, given))
