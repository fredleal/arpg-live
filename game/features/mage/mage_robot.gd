class_name MageRobot
extends CirclingRobot
## Plays the mage: around the enemies, with the four skills and the charged bolt on groups.

## An enemy this near makes it blink away.
const TOO_NEAR := 1.5
## It waits for this many before it spends a skill.
const GROUP := 3


func _strike(simulation: Simulation, hero: SimActor) -> SimCommand:
	var blink := SimCommand.skill_at(HERO, 3, _away(hero))
	if _room(hero) < TOO_NEAR and _allowed(simulation, blink):
		return blink
	# Meteor, vortex and wave of ice.
	for slot: int in [4, 1, 2]:
		var command := SimCommand.skill_at(HERO, slot)
		if _allowed(simulation, command) and _reaches(simulation, hero, slot) >= GROUP:
			return command
	var charge := SimCommand.heavy(HERO)
	var bolt := hero.stats.heavy
	var point := SpellRules.best_point(simulation, hero, bolt)
	if not _allowed(simulation, charge) or point == Vector2.INF:
		return null
	var many := SpellRules.group(simulation, hero, point, bolt).size()
	return charge if many >= GROUP else null


## The enemies that the skill in `slot` would reach now.
static func _reaches(simulation: Simulation, hero: SimActor, slot: int) -> int:
	var skill := hero.stats.skills[slot - 1] as AreaSkill
	var point := SpellRules.best_point(simulation, hero, skill.attack)
	if point == Vector2.INF:
		return 0
	var wave := skill as IceWaveSkill
	if wave != null:
		var way := ArrowRules.toward(hero.position, point)
		return wave.reached(simulation, hero, way).size()
	return SpellRules.group(simulation, hero, point, skill.attack).size()


func _room(hero: SimActor) -> float:
	var least := INF
	for each: SimActor in _eyes.enemies:
		least = minf(least, hero.position.distance_to(each.position))
	return least


## A point away from the nearest enemy.
func _away(hero: SimActor) -> Vector2:
	var foe := PowerUpRules.nearest(_eyes.enemies, hero.position, [])
	return hero.position + Vector2.RIGHT if foe == null else hero.position * 2 - foe.position
