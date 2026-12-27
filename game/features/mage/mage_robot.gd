class_name MageRobot
extends CarefulRobot
## Plays the mage: dodges as `CarefulRobot` does, walks around the enemies while its bolts leave by
## themselves, and uses the four skills and the charged bolt on groups.

## Meters it keeps from the middle of the enemies.
const ROUND := 5.0
## Radians ahead on that circle that it walks to.
const AHEAD := 0.6
## An enemy this near makes it blink away.
const TOO_NEAR := 1.5
## It waits for this many before it spends a skill.
const GROUP := 3

## Which way round it walks: 1 or -1.
var _turn := 1.0


## A charge under way is let go when it is full, whatever else happens.
func commands(simulation: Simulation) -> Array[SimCommand]:
	var hero := simulation.actor(HERO)
	if hero.held_since != 0 and HeavyRules.is_full(simulation, hero):
		return [SimCommand.let_go(HERO, Vector2.ZERO)]
	return super(simulation)


func _go_on(simulation: Simulation, hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	if _eyes.enemies.is_empty():
		return super(simulation, hero, danger)
	var found := _spell(simulation, hero)
	if found == null:
		return _round(simulation, hero, danger) + _choose(simulation, hero)
	return [found]


## The skill or the charge to use now, or null.
func _spell(simulation: Simulation, hero: SimActor) -> SimCommand:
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


static func _allowed(simulation: Simulation, command: SimCommand) -> bool:
	return CommandRules.why_ignored(simulation, command).is_empty()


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


## Walks on a circle around the enemies, and turns back where the floor ends.
func _round(simulation: Simulation, hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	var middle := Vector2.ZERO
	for each: SimActor in _eyes.enemies:
		middle += each.position / _eyes.enemies.size()
	var out := ArrowRules.toward(middle, hero.position)
	var to := middle + out.rotated(AHEAD * _turn) * ROUND
	if simulation.inside_bounds(to) != to:
		_turn = -_turn
		to = middle + out.rotated(AHEAD * _turn) * ROUND
	return _walk_clear(hero, danger, simulation.inside_bounds(to))


## Chooses the middle of the best group for the bolts, without stopping.
func _choose(simulation: Simulation, hero: SimActor) -> Array[SimCommand]:
	var target := RobotRanged.target(simulation, hero, null)
	var moving := hero.order == SimActor.Order.MOVE
	if target == null or not moving or hero.chosen == target.id:
		return []
	return [SimCommand.attack(HERO, target.id)]


func _room(hero: SimActor) -> float:
	var least := INF
	for each: SimActor in _eyes.enemies:
		least = minf(least, hero.position.distance_to(each.position))
	return least


## A point away from the nearest enemy.
func _away(hero: SimActor) -> Vector2:
	var foe := PowerUpRules.nearest(_eyes.enemies, hero.position, [])
	return hero.position + Vector2.RIGHT if foe == null else hero.position * 2 - foe.position
