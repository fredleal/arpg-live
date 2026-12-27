class_name WarriorSkills
extends RefCounted
## How the robots use the parry and the earthquake of the warrior. Both leave the order as it is.

const HERO := DungeonRobot.HERO
## The earthquake waits for this many in reach, or for a boss.
const GROUP := 3
## Ticks before a hit lands that the guard goes up.
const EARLY := 12


static func commands(simulation: Simulation) -> Array[SimCommand]:
	var hero := simulation.actor(HERO)
	if hero.health.is_dead():
		return []
	var found: Array[SimCommand] = []
	if _wants_quake(simulation, hero):
		found.append(SimCommand.use(HERO, "earthquake"))
	var threat := _threat(simulation, hero)
	var parry := SimCommand.use_at(HERO, "parry", threat)
	if threat != Vector2.INF and CommandRules.why_ignored(simulation, parry).is_empty():
		found.append(parry)
	return found


static func _wants_quake(simulation: Simulation, hero: SimActor) -> bool:
	var quake := SimCommand.use(HERO, "earthquake")
	if not CommandRules.why_ignored(simulation, quake).is_empty():
		return false
	var used := (hero.stats.command("earthquake") as QuakeSkill).attack
	var near := BlowRules.enemies_near(simulation, hero, hero.position, hero.reach(used))
	var boss := near.any(func(each: SimActor) -> bool: return each.stats.volley != null)
	return near.size() >= GROUP or boss


## Where a hit that is about to land comes from, or `Vector2.INF`.
static func _threat(simulation: Simulation, hero: SimActor) -> Vector2:
	for each: SimActor in simulation.near.living:
		if each.preparing != HERO or each.strike_tick - simulation.tick_count > EARLY:
			continue
		if AttackRules.is_in_reach(each.position, hero.position, each.reach(each.attack)):
			return each.position
	for arrow: Arrow in simulation.arrows:
		var close := arrow.attack.arrow_speed * EARLY / Simulation.TICKS_PER_SECOND
		var next := arrow.position.move_toward(arrow.end, close)
		var along := ArrowRules.along(arrow.position, next, hero.position)
		var at := arrow.position + arrow.position.direction_to(next) * along
		if arrow.shooter != HERO and at.distance_to(hero.position) <= ArrowRules.HIT_RADIUS:
			return arrow.position
	return Vector2.INF
