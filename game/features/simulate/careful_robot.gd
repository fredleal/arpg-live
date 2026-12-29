class_name CarefulRobot
extends RefCounted
## Plays a dungeon as a person who dodges: leaves the area of a warning, steps off the line of an
## arrow, goes back from a group to a corridor, takes better items and drinks. It only knows what
## `RobotEyes` notices, and only gives the orders a player can give.

const HERO := DungeonRobot.HERO
## It orders one item this often before it leaves it where it is.
const TRIES := 30

## Whether it uses skills and charged attacks. Without them only its walk avoids a hit.
var uses_skills := true
## Whether it goes out of its way for gold. Off, its runs are those it played before there was any.
var takes_gold := false

var _habits: RobotHabits
var _eyes: RobotEyes
var _retreat: RobotRetreat
## How often it has ordered to take each item.
var _ordered := {}


func _init(habits: RobotHabits) -> void:
	_habits = habits
	_eyes = RobotEyes.new(habits)
	_retreat = RobotRetreat.new(habits)


## The commands for the next tick: none while nothing has to change.
func commands(simulation: Simulation) -> Array[SimCommand]:
	var found := _orders(simulation) + DungeonRobot.drinks(simulation)
	# A skill on the tick of a roll would be lost in it.
	var rolls := found.any(func(each: SimCommand) -> bool: return each.skill == "dash")
	return found + _skills(simulation) if uses_skills and not rolls else found


## Those of the warrior. A robot of another class replaces this.
func _skills(simulation: Simulation) -> Array[SimCommand]:
	var hero := simulation.actor(HERO)
	if hero.health.is_dead():
		return []
	return DungeonRobot.at_a_group(simulation, hero) + WarriorSkills.commands(simulation)


## None while the order of the hero is still the right one.
func _orders(simulation: Simulation) -> Array[SimCommand]:
	var hero := simulation.actor(HERO)
	if hero.health.is_dead() or hero.is_dashing(simulation.tick_count):
		return []
	_eyes.look(simulation, hero)
	var danger := RobotDanger.new(_eyes, _habits.margin)
	if not danger.is_safe(hero.position):
		var out := danger.way_out(simulation, hero.position, _habits.dodge_steps)
		var roll := RobotRoll.instead(simulation, hero, danger, out) if uses_skills else null
		if roll != null:
			return [roll]
		if out != Vector2.INF:
			return _walk(hero, out)
	return _go_on(simulation, hero, danger)


## What it does while no warning and no arrow is on it.
func _go_on(simulation: Simulation, hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	var place := _retreat.place(simulation, hero, _eyes.enemies)
	if place != Vector2.INF:
		return _walk_clear(hero, danger, place)
	if not _eyes.enemies.is_empty():
		if SpellRules.is_spell(hero.attack):
			return _shoot(simulation, hero, danger)
		return _fight(hero, danger)
	var item := _better_item(hero)
	if item != null:
		var order := _take(hero, item)
		_ordered[item.id] = _ordered.get(item.id, 0) + order.size()
		return order
	var pile := _pile(simulation, hero) if takes_gold else Vector2.INF
	return _walk_clear(hero, danger, pile if pile != Vector2.INF else _goal(simulation))


## The nearest gold on a floor that it can see, or `INF`: a player picks up what it sees.
func _pile(simulation: Simulation, hero: SimActor) -> Vector2:
	var nearest := Vector2.INF
	for pile: GoldPile in simulation.gold.piles:
		var seen := hero.position.distance_to(pile.position) <= DungeonRobot.SIGHT
		if seen and simulation.sees(hero.position, pile.position):
			if hero.position.distance_to(pile.position) < hero.position.distance_to(nearest):
				nearest = pile.position
	return nearest


## Where it goes while it sees nothing to do.
func _goal(simulation: Simulation) -> Vector2:
	return simulation.exit_point


## Walks to `to`, but stops while the next steps would take it into danger.
func _walk_clear(hero: SimActor, danger: RobotDanger, to: Vector2) -> Array[SimCommand]:
	var ahead := hero.position.move_toward(to, _habits.margin)
	if danger.is_safe(hero.position) and not danger.is_safe(ahead):
		return _walk(hero, hero.position)
	return _walk(hero, to)


## With a bolt that bursts: keeps its distance and aims at the best group.
func _shoot(simulation: Simulation, hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	var away := RobotRanged.step_back(simulation, hero, _eyes.enemies, danger)
	if away != Vector2.INF:
		return _walk(hero, away)
	var target := RobotRanged.target(simulation, hero, null)
	if target == null or not _eyes.enemies.has(target):
		return _fight(hero, danger)
	if hero.order == SimActor.Order.ATTACK and hero.order_target == target.id:
		return []
	return [SimCommand.attack(HERO, target.id)]


## Attacks the nearest enemy, but does not walk into a warning to get to it.
func _fight(hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	var target := _target(hero)
	var reached := AttackRules.is_in_reach(hero.position, target.position, hero.attack.reach)
	var ahead := hero.position.move_toward(target.position, _habits.margin)
	if not reached and not (danger.is_safe(target.position) and danger.is_safe(ahead)):
		return _walk(hero, hero.position)
	if hero.order == SimActor.Order.ATTACK and hero.order_target == target.id:
		return []
	return [SimCommand.attack(HERO, target.id)]


## The one it attacks already while it is in reach, else the nearest.
func _target(hero: SimActor) -> SimActor:
	var nearest: SimActor = null
	var closest := INF
	for each: SimActor in _eyes.enemies:
		var distance := hero.position.distance_to(each.position)
		var current := hero.order == SimActor.Order.ATTACK and hero.order_target == each.id
		if current and distance <= hero.attack.reach:
			return each
		if distance < closest:
			nearest = each
			closest = distance
	return nearest


## The nearest item that the screen calls better (`ItemText`), or any item for an empty place.
func _better_item(hero: SimActor) -> FloorItem:
	var nearest: FloorItem = null
	for found: FloorItem in _eyes.items:
		if _ordered.get(found.id, 0) >= TRIES:
			continue
		# A potion it has no room for stays on the floor, however often it is ordered to take it.
		if found.item.kind == Item.Kind.POTION and hero.potions >= found.item.carry:
			continue
		var worn: Item = hero.worn.get(found.item.kind)
		if worn != null and ItemText.verdict(found.item, worn) != ItemText.Verdict.BETTER:
			continue
		var distance := hero.position.distance_to(found.position)
		if nearest == null or distance < hero.position.distance_to(nearest.position):
			nearest = found
	return nearest


static func _take(hero: SimActor, item: FloorItem) -> Array[SimCommand]:
	if hero.order == SimActor.Order.TAKE and hero.order_target == item.id:
		return []
	return [SimCommand.take(HERO, item.id)]


static func _walk(hero: SimActor, to: Vector2) -> Array[SimCommand]:
	var there := to == hero.position and hero.order == SimActor.Order.NONE
	# A point next to a wall is moved by the simulation a little.
	var going := hero.order == SimActor.Order.MOVE and hero.order_point.distance_to(to) < 0.5
	if there or going:
		return []
	return [SimCommand.move(HERO, to)]
