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
	# Without an aim, as a tap: the skill finds the hit by itself.
	var parry := SimCommand.use(HERO, "parry")
	var hit := IncomingRules.next(simulation, hero)
	var soon: bool = not hit.is_empty() and hit.ticks <= EARLY
	if soon and CommandRules.why_ignored(simulation, parry).is_empty():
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
