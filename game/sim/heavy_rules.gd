class_name HeavyRules
extends RefCounted
## A charged attack (ADR 0060): the actor holds its weapon up and walks slowly. Let go after
## `hold_ticks`, it hits everybody in a line in front of it and pushes the weak ones, or with a
## `burst_radius` it shoots a bolt that bursts (ADR 0063). Let go sooner,
## nothing happens here, and the attack order that the device gives next makes the normal one.

## Ticks of a press that is only a tap: it is not yet seen or heard as a charge.
const TAP_TICKS := 12


## An attack that was being prepared is given up. The order stays.
static func raise(simulation: Simulation, holder: SimActor) -> void:
	holder.preparing = 0
	holder.held_since = simulation.tick_count


## One tick of holding: it only walks.
static func hold(simulation: Simulation, holder: SimActor) -> void:
	var held := simulation.tick_count - holder.held_since
	if held == TAP_TICKS:
		simulation.events.append(SimEvent.new(SimEvent.Kind.HEAVY_RAISE, holder.id))
	if held == holder.stats.heavy.hold_ticks:
		simulation.events.append(SimEvent.new(SimEvent.Kind.HEAVY_READY, holder.id))
	if holder.order == SimActor.Order.MOVE:
		Walking.follow(simulation, holder)
		holder.stay_in_room()


## How far a held charge has come at `tick`, from 0 to 1, as it is drawn: a tap does not show yet.
static func shown_share(holder: SimActor, tick: int) -> float:
	var held := tick - holder.held_since
	if holder.held_since == 0 or held < TAP_TICKS:
		return 0.0
	return clampf(float(held) / holder.stats.heavy.hold_ticks, 0.0, 1.0)


static func is_full(simulation: Simulation, holder: SimActor) -> bool:
	if holder.held_since == 0:
		return false
	return simulation.tick_count - holder.held_since >= holder.stats.heavy.hold_ticks


static func let_go(simulation: Simulation, holder: SimActor, toward: Vector2) -> void:
	var full := is_full(simulation, holder)
	holder.held_since = 0
	if full and not ElementRules.is_blind(simulation, holder):
		_strike(simulation, holder, aim(simulation, holder, toward))


## The direction of length 1 of the line: `toward`, or without one to the nearest enemy, or else
## to the right.
static func aim(simulation: Simulation, holder: SimActor, toward: Vector2) -> Vector2:
	if not toward.is_zero_approx():
		return toward.normalized()
	if SpellRules.is_spell(holder.stats.heavy):
		var best := SpellRules.best_point(simulation, holder, holder.stats.heavy)
		if best != Vector2.INF:
			return ArrowRules.toward(holder.position, best)
	var from := holder.position
	var foes := BlowRules.enemies_near(simulation, holder, from, holder.reach(holder.stats.heavy))
	var found := PowerUpRules.nearest(foes, from, [])
	return Vector2.RIGHT if found == null else ArrowRules.toward(from, found.position)


## The enemies in the line toward `way`, which has length 1, that no wall hides.
static func reached(simulation: Simulation, holder: SimActor, way: Vector2) -> Array[SimActor]:
	var used := holder.stats.heavy
	var length := holder.reach(used)
	var far := Vector2(length, used.line_width / 2.0).length()
	var near := BlowRules.enemies_near(simulation, holder, holder.position, far)
	return near.filter(
		func(each: SimActor) -> bool:
			var offset := each.position - holder.position
			return QuickRules.in_line(offset, way, used.line_width) and offset.dot(way) <= length
	)


static func _strike(simulation: Simulation, holder: SimActor, way: Vector2) -> void:
	var used := holder.stats.heavy
	holder.heavy_ready = simulation.tick_count + holder.cooldown_of(used)
	holder.last_attack_tick = simulation.tick_count
	var event := SimEvent.new(SimEvent.Kind.HEAVY, holder.id)
	event.at = way
	simulation.events.append(event)
	if SpellRules.is_spell(used):
		var end := holder.position + way * holder.reach(used)
		simulation.arrows.append(Arrow.new(holder.id, used, holder.position, end))
		return
	var targets := reached(simulation, holder, way)
	for target: SimActor in targets:
		if not target.is_dashing(simulation.tick_count):
			StrikeRules.damage(simulation, holder, target, used)
	for target: SimActor in targets:
		if used.push > 0.0 and target.stats.max_health <= used.push_health:
			QuickRules.push_away(simulation, holder, target, used.push)
