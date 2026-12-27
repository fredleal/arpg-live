class_name MageArena
extends RefCounted
## An open room with crowds, where the robot of a class is measured: three groups of weak enemies
## that all come at once.

const ENEMY: ActorStats = preload("res://features/trial/trial_enemy.tres")
const BOUNDS := Rect2(-16, -16, 32, 32)
const GROUPS := 3
const SIZE := 8
## Meters from the hero to the middle of a group.
const AWAY := 10.0
const LIMIT := 120 * Simulation.TICKS_PER_SECOND


static func make(seed_value: int, hero_class: HeroClass) -> Simulation:
	var simulation := Simulation.new(seed_value, BOUNDS)
	simulation.hero_class = hero_class.id()
	var hero := simulation.add_actor(hero_class.armed_stats(), Vector2.ZERO)
	var enemy: ActorStats = ENEMY.duplicate()
	enemy.detection = BOUNDS.size.x * 2
	enemy.drops = null
	var rng := Rng.new(seed_value)
	var turn := rng.range_float(0.0, TAU)
	for group in GROUPS:
		var middle := Vector2.from_angle(turn + TAU * group / GROUPS) * AWAY
		for index in SIZE:
			var off := Vector2(rng.range_float(-2.0, 2.0), rng.range_float(-2.0, 2.0))
			simulation.hunt(simulation.add_actor(enemy, middle + off), hero)
	return simulation


## Plays one run to its end. `robot` gives the commands of each tick.
static func play(simulation: Simulation, robot: Callable) -> Dictionary:
	var areas := AreaCount.new()
	var hero := simulation.actor(Outcome.HERO)
	var still := 0
	while simulation.tick_count < LIMIT:
		if simulation.near.living.size() == 1 or hero.health.is_dead():
			break
		var at := hero.position
		var commands: Array[SimCommand] = robot.call(simulation)
		simulation.step(commands)
		areas.count(simulation)
		still += int(hero.position == at)
	var share := 100.0 * still / maxi(simulation.tick_count, 1)
	return {"areas": areas, "still": share, "left": simulation.near.living.size() - 1}
