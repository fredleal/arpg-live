class_name DungeonRun
extends RefCounted
## A run in a generated dungeon: reads its seed from the address and sets the simulation up.

## The hero before its weapon, for runs that are set up by hand. A run takes those of its class.
const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const DEFAULT_SEED := 1
## A larger seed would lose digits in a recording, which is JSON.
const MAX_SEED := 2147483647
## Meters around the exit of the generator in which the hero has arrived.
const EXIT_RADIUS := 1.0


## The `seed` of an address query, or `DEFAULT_SEED` when it is not a whole number in range.
static func seed_in(query: String) -> int:
	var text := BrowserAddress.parameter(query, "seed")
	# The length first: `to_int` prints an error for a number that does not fit.
	if text.length() > 11 or not text.is_valid_int() or absi(text.to_int()) > MAX_SEED:
		return DEFAULT_SEED
	return text.to_int()


## A win leads to the dungeon of the next seed, and a loss to the same one.
static func seed_after(seed_value: int, result: Outcome.Result) -> int:
	if result != Outcome.Result.WON:
		return seed_value
	return seed_value + 1 if seed_value < MAX_SEED else -MAX_SEED


## Begins a run of `world` in `dungeon`, whose enemies hunt the hero. Returns the id of the hero.
static func start(
	world: World,
	dungeon: Dungeon,
	rules: DungeonRules,
	seed_value: int,
	hero_class: HeroClass = null
) -> int:
	world.start(bounds_of(dungeon), seed_value)
	return fill(world.simulation, dungeon, rules, hero_class)


static func bounds_of(dungeon: Dungeon) -> Rect2:
	return Rect2(0, 0, dungeon.rows[0].length(), dungeon.rows.size())


## Puts the floor, the exit, the hero and the enemies of `dungeon` in a new simulation, whose
## bounds are `bounds_of` it. Returns the id of the hero.
static func fill(
	simulation: Simulation, dungeon: Dungeon, rules: DungeonRules, hero_class: HeroClass = null
) -> int:
	if hero_class == null:
		hero_class = HeroClasses.named(HeroClasses.WARRIOR)
	simulation.hero_class = hero_class.id()
	rules = ClassLoot.of(hero_class.id()).applied_to(rules)
	simulation.floor_map = dungeon.floor_map()
	simulation.exit_point = dungeon.exit
	simulation.exit_radius = EXIT_RADIUS
	simulation.close_attackers = rules.close_attackers
	var hero_id := simulation.add_actor(hero_class.armed_stats(), dungeon.start)
	for room in range(1, dungeon.enemies.size()):
		if rules.boss != null and room == dungeon.exit_room:
			_add_boss(simulation, dungeon, rules.boss, hero_id)
			continue
		var guards := PackedInt32Array()
		var group := dungeon.enemies[room]
		for place in group.size():
			var kind := rules.kind_at(room, place, group.size())
			guards.append(simulation.add_actor(kind, group[place]))
			simulation.hunt(guards[-1], hero_id)
		if dungeon.chests.has(room):
			simulation.add_chest(dungeon.chests[room], guards, rules.chest_drops)
	return hero_id


## The boss keeps to the room of the exit, and the exit stays shut while it lives.
static func _add_boss(
	simulation: Simulation, dungeon: Dungeon, stats: ActorStats, hero_id: int
) -> void:
	var id := simulation.add_actor(stats, dungeon.enemies[dungeon.exit_room][0])
	simulation.hunt(id, hero_id)
	simulation.keep_in(id, Rect2(dungeon.rooms[dungeon.exit_room]))
	simulation.exit_guard = id
