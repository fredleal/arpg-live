class_name MarksRobot
extends RefCounted
## Plays the marks test room. All styles walk to the nearest enemy and out of warnings and arrows.
## They differ only in the skills: none, the spin whenever it is ready, or gather first and then
## burst what is marked.

enum Style { WALK, EAGER, GATHER }

const HERO := DungeonRobot.HERO
const HABITS: RobotHabits = preload("res://features/simulate/careful_habits.tres")
## Meters from the hero: what the spin reaches, and how close it walks up to an enemy.
const SPIN_REACH := 3.0
const CLOSE := 1.6
## Marked enemies within reach that are worth a spin, and the marks that count.
const GROUP := 3
const MARKED := 2

var style: Style

var _eyes := RobotEyes.new(HABITS)


func _init(of_style: Style) -> void:
	style = of_style


func commands(simulation: Simulation) -> Array[SimCommand]:
	var hero := simulation.actor(HERO)
	if hero.health.is_dead():
		return []
	_eyes.look(simulation, hero)
	var found := _walk(simulation, hero)
	if style != Style.WALK:
		found.append_array(_skills(simulation, hero))
	return found


func _walk(simulation: Simulation, hero: SimActor) -> Array[SimCommand]:
	var danger := RobotDanger.new(_eyes, HABITS.margin)
	var to := hero.position
	if not danger.is_safe(hero.position):
		var out := danger.way_out(simulation, hero.position, HABITS.dodge_steps)
		to = out if out != Vector2.INF else to
	elif not _eyes.enemies.is_empty():
		var nearest := _nearest(hero)
		if hero.position.distance_to(nearest.position) > CLOSE:
			to = nearest.position
	if to == hero.position and hero.order == SimActor.Order.NONE:
		return []
	return [SimCommand.move(HERO, to)]


func _nearest(hero: SimActor) -> SimActor:
	var found: SimActor = _eyes.enemies[0]
	for each: SimActor in _eyes.enemies:
		var distance := hero.position.distance_squared_to(each.position)
		if distance < hero.position.distance_squared_to(found.position):
			found = each
	return found


func _skills(simulation: Simulation, hero: SimActor) -> Array[SimCommand]:
	var near := BlowRules.enemies_near(simulation, hero, hero.position, SPIN_REACH)
	var wanted: Array[SimCommand] = []
	if near.size() < GROUP:
		wanted.append(SimCommand.use(HERO, "chain"))
	if _spins(simulation, near):
		wanted.append(SimCommand.use(HERO, "spin"))
	return wanted.filter(
		func(each: SimCommand) -> bool: return CommandRules.why_ignored(simulation, each).is_empty()
	)


func _spins(simulation: Simulation, near: Array[SimActor]) -> bool:
	if style == Style.EAGER:
		return not near.is_empty()
	var marked := near.filter(
		func(each: SimActor) -> bool: return simulation.marks.count(each.id) >= MARKED
	)
	var all_left := near.size() == _eyes.enemies.size()
	return marked.size() >= GROUP or (all_left and not marked.is_empty())
