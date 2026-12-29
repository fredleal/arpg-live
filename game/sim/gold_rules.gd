class_name GoldRules
extends RefCounted
## The rules of gold: the dead and the chests drop it, the hero takes it by walking over it. Each
## draw follows from the seed and from who drops, so that it changes no other draw.

## Keeps the draws of chests apart from those of actors.
const CHESTS := 100000


static func drop(simulation: Simulation, dead: SimActor) -> void:
	var table := simulation.gold.table
	if table == null or dead.id == Outcome.HERO:
		return
	if dead.id == simulation.exit_guard:
		_lay(simulation, dead.id, Vector2i(table.boss_min, table.boss_max), 100, dead.position)
	elif dead.stats.mark != null:
		_lay(simulation, dead.id, Vector2i(table.elite_min, table.elite_max), 100, dead.position)
	else:
		var range := Vector2i(table.enemy_min, table.enemy_max)
		_lay(simulation, dead.id, range, table.enemy_percent, dead.position)


static func spill(simulation: Simulation, chest: Chest) -> void:
	var table := simulation.gold.table
	if table != null:
		var range := Vector2i(table.chest_min, table.chest_max)
		_lay(simulation, CHESTS + chest.id, range, 100, chest.position)


static func pick_up(simulation: Simulation) -> void:
	var state := simulation.gold
	if state.piles.is_empty():
		return
	var hero := simulation.actor(Outcome.HERO)
	if hero.health.is_dead():
		return
	for index in range(state.piles.size() - 1, -1, -1):
		if hero.position.distance_to(state.piles[index].position) <= state.table.reach:
			state.held += state.piles.pop_at(index).amount


## Gives the hero what the level of its weapon place adds. Call it once, on each floor.
static func forge(simulation: Simulation) -> void:
	var state := simulation.gold
	if state.forge > 0:
		var added := state.forge * state.table.forge_damage
		simulation.actor(Outcome.HERO).add_modifier(Modifier.new(Item.Stat.DAMAGE, added))


## The lines of the state hash. Nothing in a run without gold, so that it keeps its hash.
static func hashed(simulation: Simulation) -> String:
	var state := simulation.gold
	if state.table == null:
		return ""
	var values := [state.seed, state.held, state.forge, state.more_percent]
	var lines := "gold %d %d %d %d\n" % values
	for pile in state.piles:
		var x := StateHash.millimeters(pile.position.x)
		lines += "pile %d %d %d\n" % [pile.amount, x, StateHash.millimeters(pile.position.y)]
	return lines


static func _lay(
	simulation: Simulation, key: int, range: Vector2i, percent: int, at: Vector2
) -> void:
	var state := simulation.gold
	var rng := Rng.new(state.seed + key)
	if rng.range_int(1, 100) > percent:
		return
	var amount := rng.range_int(range.x, range.y) * (100 + state.more_percent) / 100
	state.piles.append(GoldPile.new(amount, at))
