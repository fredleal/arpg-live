class_name ArcherRobot
extends RefCounted
## Plays the archer as a simple player: keeps the enemies far, never stops walking while it sees
## one, and uses each skill when it reaches a group. It only gives the commands a player can give.

const HERO := DungeonRobot.HERO
## Meters. An enemy closer than this is walked away from, and farther than `FAR` walked to.
const NEAR := 4.0
const FAR := 6.0
## An enemy this close is jumped away from.
const DANGER := 2.0
const GROUP := 3
## Ticks from one walk command to the next, and from one side of a circle to the other.
const STEER_TICKS := 10
const SIDE_TICKS := 240
## Meters ahead that a walk is sent to.
const STRIDE := 2.0
## The ways tried when a wall is ahead, as turns from the wanted one.
const TRIES: Array[Vector2] = [
	Vector2(1, 0),
	Vector2(0.7, 0.7),
	Vector2(0.7, -0.7),
	Vector2(0, 1),
	Vector2(0, -1),
	Vector2(-0.7, 0.7),
	Vector2(-0.7, -0.7),
]


## Whether it is the one to play this hero: one that shoots and has skills that shoot.
static func plays(hero: SimActor) -> bool:
	var shoots := hero.attack.arrow_speed > 0.0
	return (
		shoots
		and hero.stats.skills.any(func(each: CommandAbility) -> bool: return each is ShotSkill)
	)


static func commands(simulation: Simulation) -> Array[SimCommand]:
	var hero := simulation.actor(HERO)
	if hero.health.is_dead():
		return []
	var found := _strikes(simulation, hero) + _walks(simulation, hero)
	return found + DungeonRobot.drinks(simulation)


## One skill or the charged arrow, when it reaches a group.
static func _strikes(simulation: Simulation, hero: SimActor) -> Array[SimCommand]:
	if hero.held_since != 0:
		if not HeavyRules.is_full(simulation, hero):
			return []
		return [SimCommand.let_go(HERO, line(simulation, hero)[0])]
	var found := strike(simulation, hero)
	if found == null:
		return []
	return [found]


## The skill or the charge to use now, or null.
static func strike(simulation: Simulation, hero: SimActor) -> SimCommand:
	for slot in range(hero.stats.skills.size(), 0, -1):
		var command := _skill(simulation, hero, slot)
		if command != null:
			return command
	var ready := CommandRules.why_ignored(simulation, SimCommand.heavy(HERO)).is_empty()
	if ready and hero.stats.heavy != null and line(simulation, hero)[1] >= GROUP:
		return SimCommand.heavy(HERO)
	return null


## The use of the skill in `slot` when it is ready and worth it, or null.
static func _skill(simulation: Simulation, hero: SimActor, slot: int) -> SimCommand:
	var plain := SimCommand.skill_at(HERO, slot)
	if not CommandRules.why_ignored(simulation, plain).is_empty():
		return null
	var skill := hero.stats.skills[slot - 1] as TitledSkill
	# It only knows its own kinds of skill.
	if not (skill is SnareSkill or skill is RainSkill or skill is ShotSkill):
		return null
	var area := skill as AreaSkill
	if area != null:
		var at := area.place(simulation, hero, plain)
		var group := SpellRules.group(simulation, hero, at, area.attack)
		return plain if group.size() >= GROUP else null
	var shot := skill as ShotSkill
	if shot.leap != null:
		var close := BlowRules.enemies_near(simulation, hero, hero.position, DANGER)
		return plain if not close.is_empty() else null
	var best := _cone(simulation, hero, hero.reach(skill.attack))
	return SimCommand.skill_at(HERO, slot, hero.position + best) if best != Vector2.ZERO else null


## The way toward the enemy with a group around the line to it, or zero.
static func _cone(simulation: Simulation, hero: SimActor, reach: float) -> Vector2:
	var foes := BlowRules.enemies_near(simulation, hero, hero.position, reach)
	for aimed: SimActor in foes:
		var way := ArrowRules.toward(hero.position, aimed.position)
		var inside := foes.filter(
			func(each: SimActor) -> bool:
				return ArcRules.is_inside(each.position - hero.position, way, 60)
		)
		if inside.size() >= GROUP:
			return way
	return Vector2.ZERO


## The way of the charged arrow that goes through the most enemies, and how many.
static func line(simulation: Simulation, hero: SimActor) -> Array:
	var best: Array = [Vector2.ZERO, 0]
	var far := hero.reach(hero.stats.heavy)
	for aimed: SimActor in BlowRules.enemies_near(simulation, hero, hero.position, far):
		var way := ArrowRules.toward(hero.position, aimed.position)
		var count := HeavyRules.reached(simulation, hero, way).size()
		if count > best[1]:
			best = [way, count]
	return best


## Away from whoever is near, toward whoever is far, and else around the nearest.
static func _walks(simulation: Simulation, hero: SimActor) -> Array[SimCommand]:
	if simulation.tick_count % STEER_TICKS != 0 and hero.order == SimActor.Order.MOVE:
		return []
	var foes := BlowRules.enemies_near(simulation, hero, hero.position, DungeonRobot.SIGHT)
	var nearest := PowerUpRules.nearest(foes, hero.position, [])
	if nearest == null:
		if hero.order == SimActor.Order.MOVE:
			return []
		return [SimCommand.move(HERO, simulation.exit_point)]
	var away := ArrowRules.toward(nearest.position, hero.position)
	var distance := hero.position.distance_to(nearest.position)
	var side := 1.0 if (simulation.tick_count / SIDE_TICKS) % 2 == 0 else -1.0
	var way := away.orthogonal() * side
	if distance < NEAR:
		way = (away * 2.0 + way).normalized()
	elif distance > FAR:
		way = -away
	return [SimCommand.move(HERO, _open(simulation, hero.position, way))]


## A point `STRIDE` ahead along `way`, turned until nothing is in the way of it.
static func _open(simulation: Simulation, from: Vector2, way: Vector2) -> Vector2:
	for turn: Vector2 in TRIES:
		var point := from + ArrowRules.turned(way, turn) * STRIDE
		var inside := point == simulation.inside_bounds(point)
		if inside and simulation.sees(from, point):
			return point
	return simulation.exit_point
